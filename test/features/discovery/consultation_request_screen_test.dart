import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_controls.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/presentation/consultation_request_screen.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/presentation/request_article.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/content_files.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import 'request_sent_navigation_test.dart' show FakePortfolio;

/// Answers each step as the test says. Nothing is sent.
class _Consultation implements ConsultationRepository {
  String? earlier;
  Object? checkError;
  bool arrived = false;

  /// What each try brings: an outcome or an error.
  final tries = <Object>[];
  final texts = <String>[];
  final articles = <List<String>>[];
  final shared = <bool>[];

  @override
  Future<String?> attempt(String owner, String lawyer) async => earlier;

  @override
  Future<bool> reconcile(String owner, String lawyer) async {
    if (checkError case final error?) throw error;
    return arrived;
  }

  @override
  Future<RequestOutcome> submit(
    String owner,
    String lawyer,
    String purpose,
    String description, {
    List<String> articles = const [],
    bool sharePhone = false,
  }) async {
    texts.add(description);
    shared.add(sharePhone);
    this.articles.add(articles);
    final next = tries.removeAt(0);
    if (next is RequestOutcome) return next;
    throw next;
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  late FakeCitizenSession auth;
  late _Consultation server;
  setUp(() {
    auth = FakeCitizenSession();
    server = _Consultation();
  });
  tearDown(() => auth.events.close());

  Future<void> open(
    WidgetTester tester, {
    Locale? locale,
    FakeProfiles? profiles,
  }) => pumpFeature(
    tester,
    locale: locale ?? const Locale('en'),
    screen: const ConsultationRequestScreen(lawyerId: 'L1'),
    overrides: [
      ...signedInOverrides(auth),
      lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
      consultationRepositoryProvider.overrideWithValue(server),
      if (profiles != null)
        citizenProfileRepositoryProvider.overrideWithValue(profiles),
    ],
  );

  Finder sendButton() => find.widgetWithText(FilledButton, 'Send Request');

  Future<void> send(WidgetTester tester, {String? text}) async {
    if (text != null) {
      await tapText(tester, 'Legal issue');
      await tester.enterText(find.byType(TextField), text);
      await settle(tester);
    }
    await tester.ensureVisible(sendButton());
    await tester.tap(sendButton());
    await settle(tester);
  }

  testWidgets('has the parts of the design in its order', (tester) async {
    await open(tester);
    var last = double.negativeInfinity;
    for (final part in [
      find.widgetWithText(FieldRow, 'Send Request'),
      find.text('To ${isolated('Synthetic Advocate')}'),
      find.text('Family\u00A0· Free cases'),
      find.text('Purpose'),
      find.widgetWithText(HaqChoice, 'Emergency'),
      find.text('Describe your question'),
      find.byType(TextField),
      find.text('Share my phone number if the lawyer accepts'),
      find.textContaining('The lawyer sees your name, city, description'),
      sendButton(),
      find.text('Information, not legal advice.'),
      find.text('What happens next'),
      find.text('The lawyer receives your request.'),
      find.textContaining('you can call them and share documents'),
      find.textContaining('more details any time'),
    ]) {
      expect(part, findsOneWidget, reason: '$part');
      final top = tester.getTopLeft(part).dy;
      expect(top, greaterThan(last), reason: '$part');
      last = top;
    }
    expect(find.text('Step 1 of 1'), findsOneWidget);
    for (final purpose in ['Legal issue', 'Just a consultation']) {
      expect(find.widgetWithText(HaqChoice, purpose), findsOneWidget);
    }
    expect(find.text('Back'), findsNothing);
  });

  group('the phone number', () {
    const withPhone = CitizenProfile(
      displayName: 'Test Citizen',
      phone: '0300-0000000',
      emergencyPhone: '0300-0000001',
    );
    Finder sharing() => find.byType(HaqSwitch);
    Finder number() => find.descendant(
      of: find.widgetWithText(LabeledField, 'Your phone number'),
      matching: find.byType(TextField),
    );

    testWidgets('is hidden, unless the person switches it on', (tester) async {
      server.tries.addAll([RequestOutcome.sent, RequestOutcome.sent]);
      await open(tester, profiles: FakeProfiles()..first = withPhone);
      expect(tester.widget<HaqSwitch>(sharing()).value, isFalse);
      expect(
        find.textContaining('stays hidden unless you share it later'),
        findsOneWidget,
      );
      await send(tester, text: 'My deposit');
      expect(server.shared, [false]);
      expect(find.textContaining('phone='), findsNothing);
    });

    testWidgets('goes along when it is on', (tester) async {
      server.tries.add(RequestOutcome.sent);
      final profiles = FakeProfiles()..first = withPhone;
      await open(tester, profiles: profiles);
      await tester.ensureVisible(sharing());
      await tester.tap(sharing());
      await settle(tester);
      expect(
        find.textContaining('stays hidden until they accept'),
        findsOneWidget,
      );
      // It is saved already.
      expect(number(), findsNothing);
      await send(tester, text: 'My deposit');
      expect(server.shared, [true]);
      expect(profiles.contacts, isEmpty);
      expect(find.textContaining('phone=1'), findsOneWidget);
    });

    testWidgets('is asked for when none is saved, and saved first', (
      tester,
    ) async {
      server.tries.add(RequestOutcome.sent);
      final profiles = FakeProfiles()
        ..first = const CitizenProfile(
          displayName: 'Test Citizen',
          emergencyPhone: '0300-0000001',
        );
      await open(tester, profiles: profiles);
      expect(number(), findsNothing);
      await tapText(tester, 'Legal issue');
      await tester.enterText(find.byType(TextField), 'My deposit');
      await tester.ensureVisible(sharing());
      await tester.tap(sharing());
      await settle(tester);
      expect(tester.widget<FilledButton>(sendButton()).onPressed, isNull);

      await tester.enterText(number(), 'my number');
      await settle(tester);
      expect(tester.widget<FilledButton>(sendButton()).onPressed, isNull);
      expect(
        find.text('Enter a phone number with digits only.'),
        findsOneWidget,
      );

      await tester.enterText(number(), ' 0300-0000002 ');
      await settle(tester);
      await send(tester);
      final saved = profiles.contacts.single;
      expect(saved.phone, '0300-0000002');
      // The number for Family Alert stays.
      expect(saved.emergency, '0300-0000001');
      expect(server.shared, [true]);
    });

    testWidgets('that cannot be saved stops the request', (tester) async {
      final profiles = FakeProfiles()
        ..first = const CitizenProfile(displayName: 'Test Citizen')
        ..contactsError = StateError('offline');
      await open(tester, profiles: profiles);
      await tapText(tester, 'Legal issue');
      await tester.enterText(find.byType(TextField), 'My deposit');
      await tester.ensureVisible(sharing());
      await tester.tap(sharing());
      await settle(tester);
      await tester.enterText(number(), '0300-0000002');
      await settle(tester);
      await send(tester);
      expect(server.texts, isEmpty);
      expect(find.textContaining('could not be saved'), findsOneWidget);
    });
  });

  group('matched rights', () {
    Future<void> openWith(WidgetTester tester, {String? from}) async {
      await pumpFeature(
        tester,
        screen: const ConsultationRequestScreen(lawyerId: 'L1'),
        overrides: [
          ...signedInOverrides(auth),
          lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
          consultationRepositoryProvider.overrideWithValue(server),
          rightsContentRepositoryProvider.overrideWithValue(
            BundledRightsContentRepository(bundle: ContentFiles()),
          ),
          if (from != null)
            requestArticleProvider.overrideWithBuild((ref, self) => from),
        ],
      );
    }

    Finder chip(String no) => find.widgetWithText(HaqChoice, 'Art. $no');
    bool chosen(WidgetTester tester, String no) =>
        tester.widget<HaqChoice>(chip(no)).selected;

    Future<void> describe(WidgetTester tester, String text) async {
      await tapText(tester, 'Legal issue');
      await tester.enterText(find.byType(TextField), text);
      await settle(tester);
    }

    Future<void> choose(WidgetTester tester, String no) async {
      await tester.ensureVisible(chip(no));
      await tester.tap(chip(no));
      await settle(tester);
    }

    testWidgets('the articles that match the words are offered, and a chosen '
        'one goes with the request', (tester) async {
      server.tries.add(RequestOutcome.sent);
      await openWith(tester);
      expect(find.text('Matched rights (optional)'), findsNothing);
      expect(find.textContaining('Art. '), findsNothing);

      await describe(tester, 'bolne ki azadi');
      expect(find.text('Matched rights (optional)'), findsOneWidget);
      expect(chosen(tester, '19'), isFalse);
      await choose(tester, '19');
      await send(tester);

      expect(server.articles.single, ['19']);
    });

    testWidgets('an article that was not chosen stays out', (tester) async {
      server.tries.add(RequestOutcome.sent);
      await openWith(tester);
      await describe(tester, 'bolne ki azadi');
      await send(tester);

      expect(server.articles.single, isEmpty);
    });

    testWidgets('the article a person came from is chosen already, and stays '
        'beside the matches', (tester) async {
      server.tries.add(RequestOutcome.sent);
      await openWith(tester, from: '14');
      expect(chosen(tester, '14'), isTrue);

      await describe(tester, 'bolne ki azadi');
      await choose(tester, '19');
      await send(tester);

      expect(server.articles.single, ['14', '19']);
    });

    testWidgets('nothing is offered while there are no articles', (
      tester,
    ) async {
      await pumpFeature(
        tester,
        screen: const ConsultationRequestScreen(lawyerId: 'L1'),
        overrides: [
          ...signedInOverrides(auth),
          lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
          consultationRepositoryProvider.overrideWithValue(server),
          rightsContentRepositoryProvider.overrideWithValue(
            BundledRightsContentRepository(
              bundle: ContentFiles(),
              drafts: false,
            ),
          ),
        ],
      );
      await tapText(tester, 'Legal issue');
      await tester.enterText(find.byType(TextField), 'bolne ki azadi');
      await settle(tester);
      expect(find.text('Matched rights (optional)'), findsNothing);
      expect(find.textContaining('Art. '), findsNothing);
    });
  });

  testWidgets('a refused request was not sent, and its text stays', (
    tester,
  ) async {
    server.tries.addAll([const RequestRefused(), RequestOutcome.sent]);
    await open(tester);
    await send(tester, text: 'My deposit');

    expect(find.textContaining('Not sent.'), findsOneWidget);
    expect(find.text('Request sent.'), findsNothing);
    expect(find.widgetWithText(TextField, 'My deposit'), findsOneWidget);

    await send(tester);
    expect(server.texts, ['My deposit', 'My deposit']);
    expect(find.textContaining('STUB /citizen/request-sent'), findsOneWidget);
  });

  testWidgets('without an answer it can be sent again, with its text', (
    tester,
  ) async {
    server.tries.addAll([StateError('no answer'), RequestOutcome.sent]);
    await open(tester);
    await send(tester, text: 'My deposit');

    expect(find.textContaining('It cannot arrive twice.'), findsOneWidget);
    expect(find.text('Request sent.'), findsNothing);
    expect(find.widgetWithText(TextField, 'My deposit'), findsOneWidget);

    await send(tester);
    expect(find.textContaining('STUB /citizen/request-sent'), findsOneWidget);
  });

  testWidgets('a changed text is never shown as sent when the first arrived', (
    tester,
  ) async {
    server.tries.addAll([
      StateError('no answer'),
      RequestOutcome.earlierArrived,
    ]);
    await open(tester);
    await send(tester, text: 'My deposit');
    await tester.enterText(find.byType(TextField), 'Another text');
    await send(tester);

    expect(
      find.textContaining('The lawyer sees the text you sent first'),
      findsOneWidget,
    );
    expect(find.textContaining('STUB'), findsNothing);
    expect(tester.widget<FilledButton>(sendButton()).onPressed, isNull);
  });

  testWidgets('an earlier request that cannot be checked offers to try again', (
    tester,
  ) async {
    server
      ..earlier = 'key'
      ..checkError = StateError('offline');
    await open(tester);
    expect(
      find.textContaining('whether your earlier request arrived'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(sendButton()).onPressed, isNull);

    server.checkError = null;
    await tapText(tester, 'Try again');
    expect(
      find.textContaining('whether your earlier request arrived'),
      findsNothing,
    );
    server.tries.add(RequestOutcome.sent);
    await send(tester, text: 'My deposit');
    expect(find.textContaining('STUB /citizen/request-sent'), findsOneWidget);
  });

  testWidgets('an earlier request that arrived is shown as sent', (
    tester,
  ) async {
    server
      ..earlier = 'key'
      ..arrived = true;
    await open(tester);
    expect(find.text('Request sent.'), findsOneWidget);
    expect(tester.widget<FilledButton>(sendButton()).onPressed, isNull);
  });

  testWidgets('the failures are in Urdu in the Urdu app', (tester) async {
    server.tries.add(const RequestRefused());
    await open(tester, locale: const Locale('ur'));
    await tapText(tester, 'قانونی مسئلہ');
    await tester.enterText(find.byType(TextField), 'میری رقم');
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'درخواست بھیجیں'));
    await settle(tester);
    expect(find.textContaining('درخواست نہیں بھیجی گئی۔'), findsOneWidget);
  });
}
