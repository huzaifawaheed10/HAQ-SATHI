import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/cases/presentation/new_case_screen.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:haqsathi/features/discovery/data/request_follow_up_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/presentation/consultation_request_screen.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_portfolio_screen.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:haqsathi/features/notices/data/supabase_notices_repository.dart';
import 'package:haqsathi/features/notices/presentation/notices_screen.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/profile/presentation/citizen_history_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/app_harness.dart';
import '../support/fake_notices.dart';
import '../support/fake_phone_sharing.dart';
import '../support/feature_test_harness.dart';
import '../support/profile_fakes.dart';
import 'discovery/request_sent_navigation_test.dart' show FakePortfolio;

class _FollowUp implements RequestFollowUpRepository {
  bool open = false;
  Object? cancelError;
  final cancelled = <String>[];

  @override
  Future<bool> hasOpenRequest(String owner, String lawyer) async => open;

  @override
  Future<void> cancel(String owner, String requestId) async {
    if (cancelError case final error?) throw error;
    cancelled.add(requestId);
  }
}

class _Sending implements ConsultationRepository {
  final sent = <String>[];

  @override
  Future<String?> attempt(String owner, String lawyer) async => null;

  @override
  Future<RequestOutcome> submit(
    String owner,
    String lawyer,
    String purpose,
    String description, [
    List<String> articles = const [],
  ]) async {
    sent.add(description);
    return RequestOutcome.sent;
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _History implements CitizenHistoryRepository {
  List<SentRequest> requests = const [];
  int loads = 0;

  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<CitizenHistory> load(String owner) async {
    loads++;
    return CitizenHistory(requests, const []);
  }
}

class _Work implements LawyerWorkRepository {
  List<LawyerWorkItem> requests = const [];
  final decisions = <bool>[];
  int loads = 0;

  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<void> decide(String owner, String requestId, bool accept) async =>
      decisions.add(accept);

  @override
  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    if (!cases) loads++;
    return cases ? const [] : requests;
  }
}

const _lawyer = AccountStatus(
  role: AccountRole.lawyer,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.verified,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

const _request = LawyerWorkItem(
  id: 'r1',
  title: 'legal_issue',
  status: 'sent',
  body: 'Synthetic words',
  citizenName: 'Synthetic Person',
  citizenCity: 'Peshawar',
);

SentRequest _sent({required Duration ago, String status = 'sent'}) =>
    SentRequest(
      'Synthetic words',
      status,
      id: 'r1',
      lawyerName: 'Synthetic Advocate',
      sentAt: DateTime.now().subtract(ago),
    );

void main() {
  late FakeCitizenSession auth;
  late _FollowUp followUp;
  late _Sending sending;
  late _History history;
  late _Work work;
  late FakeProfiles profiles;
  late FakePhoneSharing phone;
  late FakeNotices notices;
  late List<Uri> opened;

  setUp(() {
    auth = FakeCitizenSession();
    followUp = _FollowUp();
    sending = _Sending();
    history = _History();
    work = _Work();
    profiles = FakeProfiles();
    phone = FakePhoneSharing();
    notices = FakeNotices();
    opened = [];
  });
  tearDown(() => auth.events.close());

  Future<void> open(
    WidgetTester tester,
    Widget screen, {
    AccountStatus? account,
  }) {
    if (account != null) auth.status = account;
    return pumpFeature(
      tester,
      screen: screen,
      overrides: [
        ...signedInOverrides(auth),
        requestFollowUpRepositoryProvider.overrideWithValue(followUp),
        consultationRepositoryProvider.overrideWithValue(sending),
        lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
        citizenHistoryRepositoryProvider.overrideWithValue(history),
        citizenProfileRepositoryProvider.overrideWithValue(profiles),
        lawyerWorkRepositoryProvider.overrideWithValue(work),
        phoneSharingRepositoryProvider.overrideWithValue(phone),
        noticesRepositoryProvider.overrideWithValue(notices),
        externalAppProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
      ],
    );
  }

  const form = ConsultationRequestScreen(lawyerId: 'L1');

  group('Send Request', () {
    testWidgets('says what the lawyer will see', (tester) async {
      await open(tester, form);
      expect(
        find.text(
          'The lawyer will see your name and city, not your phone number.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('asks for a name when none is saved, and saves it first', (
      tester,
    ) async {
      profiles.first = const CitizenProfile(city: 'Peshawar');
      await open(tester, form);
      await tapText(tester, 'Legal issue');
      await tester.enterText(
        find.widgetWithText(TextField, 'Description'),
        'My deposit',
      );
      await settle(tester);
      FilledButton send() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Send Request'),
      );
      expect(send().onPressed, isNull);

      await tester.enterText(
        find.widgetWithText(TextField, 'Your name'),
        'Synthetic Person',
      );
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Send Request'));
      await settle(tester);

      expect(profiles.details.single.name, 'Synthetic Person');
      expect(profiles.details.single.city, 'Peshawar');
      expect(sending.sent, ['My deposit']);
    });

    testWidgets('warns that an emergency may not be seen for hours', (
      tester,
    ) async {
      await open(tester, form);
      expect(find.textContaining('may not see this for hours'), findsNothing);
      await tapText(tester, 'Emergency');

      expect(find.textContaining('may not see this for hours'), findsOneWidget);
      expect(find.text('Emergency Guide'), findsOneWidget);
      await tapText(tester, 'Call 15');
      expect(opened.single, Uri(scheme: 'tel', path: '15'));
    });

    testWidgets('offers the open request instead of a second one', (
      tester,
    ) async {
      followUp.open = true;
      await open(tester, form);

      expect(find.text('Send Request'), findsOneWidget); // the page title
      expect(find.widgetWithText(FilledButton, 'Send Request'), findsNothing);
      await tapText(tester, 'View your request');
      expect(find.text('STUB $citizenHistoryPath'), findsOneWidget);
    });

    testWidgets("a lawyer's page offers it too", (tester) async {
      followUp.open = true;
      await open(tester, const LawyerPortfolioScreen(lawyerId: 'L1'));

      expect(find.text('Send Request'), findsNothing);
      expect(find.text('View your request'), findsOneWidget);
    });
  });

  group('History', () {
    testWidgets('a request without an answer can be cancelled, after asking', (
      tester,
    ) async {
      history.requests = [_sent(ago: const Duration(hours: 1))];
      await open(tester, const CitizenHistoryScreen());
      expect(find.textContaining('No answer after 3 days'), findsNothing);

      await tapText(tester, 'Cancel request');
      await tapText(tester, 'Keep it');
      expect(followUp.cancelled, isEmpty);

      final loads = history.loads;
      await tapText(tester, 'Cancel request');
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel request'));
      await settle(tester);
      expect(followUp.cancelled, ['r1']);
      expect(history.loads, greaterThan(loads));
    });

    testWidgets('a cancel that cannot be done says so', (tester) async {
      history.requests = [_sent(ago: const Duration(hours: 1))];
      followUp.cancelError = const RequestCancelUnavailable();
      await open(tester, const CitizenHistoryScreen());
      await tapText(tester, 'Cancel request');
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel request'));
      await settle(tester);

      expect(find.text('Cancelling is not available yet.'), findsOneWidget);
    });

    testWidgets('after 3 days without an answer it suggests another lawyer', (
      tester,
    ) async {
      history.requests = [_sent(ago: const Duration(days: 4))];
      await open(tester, const CitizenHistoryScreen());

      expect(find.textContaining('No answer after 3 days'), findsOneWidget);
      await tapText(tester, 'Find another lawyer');
      expect(find.text('STUB $lawyerDirectoryPath'), findsOneWidget);
    });

    testWidgets('an answered request has neither', (tester) async {
      history.requests = [
        _sent(ago: const Duration(days: 4), status: 'declined'),
      ];
      await open(tester, const CitizenHistoryScreen());

      expect(find.text('Cancel request'), findsNothing);
      expect(find.textContaining('No answer after 3 days'), findsNothing);
    });

    testWidgets('after acceptance it names the next step and opens the phone '
        'field', (tester) async {
      history.requests = [
        _sent(ago: const Duration(days: 1), status: 'accepted'),
      ];
      phone = FakePhoneSharing(hasPhone: false);
      await open(tester, const CitizenHistoryScreen());

      expect(
        find.text('Next step: share your number, or call.'),
        findsOneWidget,
      );
      await tapText(tester, 'Add your phone number');
      expect(find.text('STUB $citizenProfilePath?field=phone'), findsOneWidget);
    });
  });

  group("the lawyer's requests", () {
    const screen = LawyerWorkScreen(cases: false);

    testWidgets('show who wrote, by name and city', (tester) async {
      work.requests = const [_request];
      await open(tester, screen, account: _lawyer);

      expect(find.textContaining('Synthetic Person'), findsOneWidget);
      expect(find.textContaining('Peshawar'), findsWidgets);
    });

    testWidgets('a request without a name still shows', (tester) async {
      work.requests = const [
        LawyerWorkItem(id: 'r1', title: 'legal_issue', status: 'sent'),
      ];
      await open(tester, screen, account: _lawyer);

      expect(find.textContaining('From:'), findsNothing);
      expect(find.text('Accept'), findsOneWidget);
    });

    testWidgets('Decline asks once first', (tester) async {
      work.requests = const [_request];
      await open(tester, screen, account: _lawyer);

      await tapText(tester, 'Decline');
      await tapText(tester, 'Keep it');
      expect(work.decisions, isEmpty);

      await tapText(tester, 'Decline');
      await tester.tap(find.widgetWithText(FilledButton, 'Decline'));
      await settle(tester);
      expect(work.decisions, [false]);
    });

    testWidgets("New Case fills in the client's name", (tester) async {
      work.requests = const [
        LawyerWorkItem(
          id: 'r1',
          title: 'legal_issue',
          status: 'accepted',
          citizenName: 'Synthetic Person',
        ),
      ];
      await open(
        tester,
        const NewCaseScreen(requestId: 'r1'),
        account: _lawyer,
      );

      expect(
        find.widgetWithText(TextField, 'Synthetic Person'),
        findsOneWidget,
      );
    });
  });

  group('a link to the phone field opens it', () {
    for (final (who, account, path) in [
      ('citizen', eligibleCitizen, citizenProfilePath),
      ('lawyer', _lawyer, lawyerProfilePath),
    ]) {
      testWidgets('in the $who profile', (tester) async {
        final app = await pumpApp(tester, account: account);
        await app.go('$path?field=phone');

        // The first number field is the person's own phone.
        final own = tester
            .widgetList<EditableText>(find.byType(EditableText))
            .firstWhere((field) => field.keyboardType == TextInputType.phone);
        expect(own.focusNode.hasFocus, isTrue);
      });
    }
  });

  group('reload', () {
    Future<void> comeBack(WidgetTester tester) async {
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester);
    }

    Future<void> pullDown(WidgetTester tester) async {
      await tester.fling(
        find.byType(Scrollable).first,
        const Offset(0, 900),
        1500,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
    }

    for (final (name, screen, account, loads) in [
      ('History', const CitizenHistoryScreen(), eligibleCitizen, () => 0),
      ('Requests', const LawyerWorkScreen(cases: false), _lawyer, () => 1),
      ('Notices', const NoticesScreen(lawyer: false), eligibleCitizen, () => 2),
    ]) {
      testWidgets('$name reloads on coming back and on pulling down', (
        tester,
      ) async {
        await open(tester, screen, account: account);
        int count() => switch (loads()) {
          0 => history.loads,
          1 => work.loads,
          _ => notices.loads,
        };
        final first = count();
        await comeBack(tester);
        expect(count(), greaterThan(first));

        final second = count();
        await pullDown(tester);
        expect(count(), greaterThan(second));
      });
    }
  });
}
