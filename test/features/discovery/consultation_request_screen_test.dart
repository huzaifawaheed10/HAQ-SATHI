import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/presentation/consultation_request_screen.dart';
import 'package:material_ui/material_ui.dart';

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
    String description,
  ) async {
    texts.add(description);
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

  Future<void> open(WidgetTester tester, {Locale? locale}) => pumpFeature(
    tester,
    locale: locale ?? const Locale('en'),
    screen: const ConsultationRequestScreen(lawyerId: 'L1'),
    overrides: [
      ...signedInOverrides(auth),
      lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
      consultationRepositoryProvider.overrideWithValue(server),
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
