import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart'
    show CaseSharing;
import 'package:haqsathi/features/contacts/domain/contact_state.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/presentation/citizen_history_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../support/fake_phone_sharing.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

const _lawyerGone = 'This lawyer is not available in HaqSathi now.';
const _askAnother = 'You can end this request and ask another lawyer.';
const _personGone = "This person's account is not active now.";
const _lawyerGoneUr = 'یہ وکیل اس وقت حق ساتھی میں دستیاب نہیں۔';
const _askAnotherUr = 'آپ یہ درخواست ختم کر کے کسی اور وکیل سے پوچھ سکتے ہیں۔';
const _personGoneUr = 'اس شخص کا اکاؤنٹ اس وقت فعال نہیں۔';

final class _History implements CitizenHistoryRepository {
  _History(this.history);
  CitizenHistory history;
  int loads = 0;

  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<CitizenHistory> load(String owner) async {
    loads++;
    return history;
  }
}

final class _Work implements LawyerWorkRepository {
  _Work({this.requests = const [], this.cases = const []});
  final List<LawyerWorkItem> requests;
  final List<LawyerWorkItem> cases;
  int loads = 0;

  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    loads++;
    return cases ? this.cases : requests;
  }
}

SentRequest _request([ContactState contact = ContactState.active]) =>
    SentRequest(
      'Synthetic request',
      'accepted',
      id: 'r1',
      purpose: 'consultation',
      contact: contact,
    );

SharedCase _case([
  ContactState contact = ContactState.active,
  bool withdrawn = false,
]) => SharedCase(
  id: 'k1',
  title: 'Synthetic case',
  court: 'Synthetic Court',
  stage: 'hearing',
  progressPercent: 20,
  updates: const [CaseUpdate('Synthetic update')],
  withdrawn: withdrawn,
  contact: contact,
);

void main() {
  late FakeCitizenSession auth;
  late FakePhoneSharing sharing;
  setUp(() {
    auth = FakeCitizenSession();
    sharing = FakePhoneSharing(canShare: false, canEnd: true);
  });
  tearDown(() => auth.events.close());

  group('a citizen', () {
    late _History history;

    Future<void> open(
      WidgetTester tester, {
      List<SentRequest> requests = const [],
      List<SharedCase> cases = const [],
      Locale locale = const Locale('en'),
    }) {
      history = _History(CitizenHistory(requests, cases));
      return pumpFeature(
        tester,
        screen: const CitizenHistoryScreen(),
        locale: locale,
        overrides: [
          ...signedInOverrides(auth),
          citizenHistoryRepositoryProvider.overrideWithValue(history),
          phoneSharingRepositoryProvider.overrideWithValue(sharing),
        ],
      );
    }

    for (final (locale, gone, askAnother, numbers) in const [
      ('en', _lawyerGone, _askAnother, 'Phone numbers'),
      ('ur', _lawyerGoneUr, _askAnotherUr, 'فون نمبر'),
    ]) {
      testWidgets('reads on the request that the lawyer is gone ($locale)', (
        tester,
      ) async {
        await open(
          tester,
          requests: [_request(ContactState.goneCanEnd)],
          locale: Locale(locale),
        );

        expect(find.text('$gone $askAnother'), findsOneWidget);
        // Nothing asks for a number or a call, and nothing asks the server.
        expect(find.text(numbers), findsNothing);
        expect(sharing.asked, isEmpty);
      });
    }

    testWidgets('sees neither the old hints nor "not listed now" there', (
      tester,
    ) async {
      await open(tester, requests: [_request(ContactState.goneCanEnd)]);

      expect(find.textContaining('share your number'), findsNothing);
      expect(find.textContaining('or call'), findsNothing);
      expect(find.textContaining('not listed now'), findsNothing);
      expect(find.text('Accepted'), findsOneWidget);
      expect(find.text('Block'), findsOneWidget);
    });

    testWidgets('ends that request, after a question', (tester) async {
      await open(tester, requests: [_request(ContactState.goneCanEnd)]);
      final loads = history.loads;

      await tapText(tester, 'End request');
      expect(sharing.ends, 0);
      expect(find.textContaining('This cannot be undone.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'End request'));
      await settle(tester);

      expect(sharing.ends, 1);
      expect(history.loads, loads + 1);
    });

    testWidgets('keeps it by saying no', (tester) async {
      await open(tester, requests: [_request(ContactState.goneCanEnd)]);
      await tapText(tester, 'End request');
      await tapText(tester, 'Cancel');
      expect(sharing.ends, 0);
    });

    testWidgets('is told when the end is not confirmed', (tester) async {
      sharing.onEnd = () async => throw StateError('network');
      await open(tester, requests: [_request(ContactState.goneCanEnd)]);
      await tapText(tester, 'End request');
      await tester.tap(find.widgetWithText(FilledButton, 'End request'));
      await settle(tester);

      expect(
        find.text(
          'Could not confirm whether the request has ended. Pull down to check.',
        ),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'End request'),
        findsOneWidget,
      );
    });

    testWidgets('finds another lawyer from there', (tester) async {
      await open(tester, requests: [_request(ContactState.goneCanEnd)]);
      await tapText(tester, 'Find another lawyer');
      expect(find.text('STUB $lawyerDirectoryPath'), findsOneWidget);
    });

    testWidgets('keeps the shared updates, with the same sentence', (
      tester,
    ) async {
      await open(tester, cases: [_case(ContactState.goneCanEnd, true)]);

      expect(find.text('$_lawyerGone $_askAnother'), findsOneWidget);
      expect(find.textContaining('Synthetic update'), findsOneWidget);
      // It would tell a deleted account from a suspended one.
      expect(find.text('Future sharing withdrawn'), findsNothing);
      // The request has the button.
      expect(find.text('End request'), findsNothing);
    });

    testWidgets('is not told to end a request that has ended', (tester) async {
      await open(tester, cases: [_case(ContactState.gone)]);
      expect(find.text(_lawyerGone), findsOneWidget);
      expect(find.textContaining(_askAnother), findsNothing);
    });

    testWidgets('sees none of this while the lawyer is there', (tester) async {
      await open(
        tester,
        requests: [_request()],
        cases: [_case(ContactState.active, true)],
      );
      expect(find.textContaining(_lawyerGone), findsNothing);
      expect(find.text('Phone numbers'), findsOneWidget);
      expect(find.text('Future sharing withdrawn'), findsOneWidget);
      expect(find.text('Lawyer: not listed now'), findsNWidgets(2));
    });
  });

  group('a lawyer', () {
    late _Work work;

    Future<void> open(
      WidgetTester tester, {
      List<LawyerWorkItem> requests = const [],
      List<LawyerWorkItem> cases = const [],
      Locale locale = const Locale('en'),
    }) async {
      auth.status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: reviewedDevelopmentConsentVersion,
        hasCurrentConsent: true,
      );
      work = _Work(requests: requests, cases: cases);
      await pumpFeature(
        tester,
        screen: LawyerWorkScreen(cases: cases.isNotEmpty),
        locale: locale,
        overrides: [
          ...signedInOverrides(auth),
          lawyerWorkRepositoryProvider.overrideWithValue(work),
          phoneSharingRepositoryProvider.overrideWithValue(sharing),
        ],
      );
      if (cases.isEmpty) {
        await tapText(
          tester,
          locale.languageCode == 'ur' ? 'قبول (1)' : 'Accepted (1)',
        );
      }
    }

    LawyerWorkItem request(ContactState contact) => LawyerWorkItem(
      id: 'r1',
      title: 'consultation',
      status: 'accepted',
      body: 'Synthetic request',
      citizenName: 'Synthetic Citizen',
      contact: contact,
    );

    for (final (locale, gone, numbers) in const [
      ('en', _personGone, 'Phone numbers'),
      ('ur', _personGoneUr, 'فون نمبر'),
    ]) {
      testWidgets('reads on the request that the person is gone ($locale)', (
        tester,
      ) async {
        await open(
          tester,
          requests: [request(ContactState.goneCanEnd)],
          locale: Locale(locale),
        );

        expect(find.text(gone), findsOneWidget);
        expect(find.text(numbers), findsNothing);
        expect(sharing.asked, isEmpty);
      });
    }

    testWidgets('is not asked to make a case or to call', (tester) async {
      await open(tester, requests: [request(ContactState.goneCanEnd)]);

      expect(find.text('New case from this request'), findsNothing);
      expect(find.textContaining('share your number'), findsNothing);
      expect(find.text('Find another lawyer'), findsNothing);
      expect(find.text('Report this person'), findsOneWidget);
      expect(find.text('Block'), findsOneWidget);
    });

    testWidgets('can end the request', (tester) async {
      await open(tester, requests: [request(ContactState.goneCanEnd)]);
      final loads = work.loads;
      await tapText(tester, 'End request');
      await tester.tap(find.widgetWithText(FilledButton, 'End request'));
      await settle(tester);
      expect(sharing.ends, 1);
      expect(work.loads, greaterThan(loads));
    });

    testWidgets('cannot end one that has a case', (tester) async {
      await open(tester, requests: [request(ContactState.gone)]);
      expect(find.text(_personGone), findsOneWidget);
      expect(find.text('End request'), findsNothing);
    });

    testWidgets('reads it on the case too, and keeps the case', (tester) async {
      await open(
        tester,
        cases: const [
          LawyerWorkItem(
            id: 'c1',
            title: 'Synthetic case',
            status: 'filed',
            clientName: 'Synthetic Client',
            sharing: CaseSharing.shared,
            contact: ContactState.gone,
          ),
          LawyerWorkItem(id: 'c2', title: 'Another case', status: 'filed'),
        ],
      );
      expect(find.text(_personGone), findsOneWidget);
      expect(find.textContaining('Synthetic Client'), findsOneWidget);
      expect(find.textContaining('Move to next stage'), findsNWidgets(2));
    });
  });
}
