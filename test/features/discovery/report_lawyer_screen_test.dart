import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/report_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/presentation/report_lawyer_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import 'request_sent_navigation_test.dart' show FakePortfolio;

/// No earlier report attempt is saved on this device.
class _NoReportAttempt extends ReportAttemptStore {
  @override
  Future<String?> read(String owner, String lawyer) async => null;
}

/// Answers each step as the test says. Nothing is sent.
class _Reports implements ReportRepository {
  int held = 0;
  Object? countError;

  /// Whether the admin still has a report open.
  bool open = false;
  Object? openError;

  /// What each try brings: null when it arrives, or an error.
  final tries = <Object?>[];

  /// Whether a try without an answer arrived all the same.
  bool arrives = false;
  final texts = <String?>[];

  @override
  Future<int> count(String owner, String lawyer) async {
    if (countError case final error?) throw error;
    return held;
  }

  @override
  Future<bool> hasOpen(String owner, String lawyer) async {
    if (openError case final error?) throw error;
    return open;
  }

  @override
  Future<void> submit(
    String owner,
    String lawyer,
    String reason,
    String? details,
  ) async {
    texts.add(details);
    final problem = tries.removeAt(0);
    if (problem == null || arrives) held++;
    if (problem != null) throw problem;
  }
}

class _Attempts extends ReportAttemptStore {
  String? saved;

  @override
  Future<String?> read(String owner, String lawyer) async => saved;

  @override
  Future<void> write(String owner, String lawyer, String state) async =>
      saved = state;

  @override
  Future<void> remove(String owner, String lawyer) async => saved = null;
}

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  testWidgets(
    'Report Lawyer shows the lawyer with city and what the admin can do',
    (tester) async {
      await pumpFeature(
        tester,
        screen: const ReportLawyerScreen(lawyerId: 'L1'),
        overrides: [
          ...signedInOverrides(auth),
          reportAttemptStoreProvider.overrideWithValue(_NoReportAttempt()),
          lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
        ],
      );

      // Design frame S20: the lawyer card shows specialty and city.
      expect(find.text('Synthetic Advocate'), findsOneWidget);
      expect(find.text('Family\u00A0· Synthetic City'), findsOneWidget);
      expect(
        find.text('The admin can dismiss it or suspend the lawyer.'),
        findsOneWidget,
      );
      expect(
        find.text('Repeated reports about a lawyer are flagged.'),
        findsOneWidget,
      );
      expect(find.text('To Admin'), findsOneWidget);
      expect(find.text('Back'), findsNothing);
      expect(
        find.widgetWithText(FilledButton, 'Send to Admin'),
        findsOneWidget,
      );
    },
  );

  group('when sending goes wrong,', () {
    late _Reports server;
    late _Attempts attempts;
    setUp(() {
      server = _Reports();
      attempts = _Attempts();
    });

    Future<void> open(WidgetTester tester, {Locale? locale}) => pumpFeature(
      tester,
      locale: locale ?? const Locale('en'),
      screen: const ReportLawyerScreen(lawyerId: 'L1'),
      overrides: [
        ...signedInOverrides(auth),
        reportAttemptStoreProvider.overrideWithValue(attempts),
        reportRepositoryProvider.overrideWithValue(server),
        lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
      ],
    );

    Finder sendButton() => find.widgetWithText(FilledButton, 'Send to Admin');
    bool canSend(WidgetTester tester) =>
        tester.widget<FilledButton>(sendButton()).onPressed != null;

    Future<void> send(WidgetTester tester, {String? text}) async {
      if (text != null) {
        await tapText(tester, 'Other');
        await tester.enterText(find.byType(TextField), text);
        await settle(tester);
      }
      await tester.ensureVisible(sendButton());
      await tester.tap(sendButton());
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Send'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
    }

    void expectNothingSent() {
      expect(find.textContaining('Not sent.'), findsOneWidget);
      expect(find.text('Report sent.'), findsNothing);
      expect(find.widgetWithText(TextField, 'Asked for more'), findsOneWidget);
    }

    testWidgets('no connection: nothing was sent, and the text stays', (
      tester,
    ) async {
      server.countError = StateError('offline');
      await open(tester);
      await send(tester, text: 'Asked for more');
      expectNothingSent();
      expect(server.texts, isEmpty);
      expect(attempts.saved, isNull);

      server
        ..countError = null
        ..tries.add(null);
      await send(tester);
      expect(find.text('Report sent.'), findsOneWidget);
      expect(server.texts, ['Asked for more']);
    });

    testWidgets('a refusal: nothing was sent, and it can be sent again', (
      tester,
    ) async {
      server.tries.addAll([const ReportRefused(notAllowed: false), null]);
      await open(tester);
      await send(tester, text: 'Asked for more');
      expectNothingSent();
      expect(attempts.saved, isNull);

      await send(tester);
      expect(find.text('Report sent.'), findsOneWidget);
    });

    testWidgets('a citizen who may not report is told so', (tester) async {
      server.tries.add(const ReportRefused(notAllowed: true));
      await open(tester);
      await send(tester, text: 'Asked for more');
      expect(
        find.text('You are not authorized to submit this report.'),
        findsOneWidget,
      );
      expect(find.text('Report sent.'), findsNothing);
    });

    testWidgets('no answer, but it arrived: the check finds it', (
      tester,
    ) async {
      server
        ..arrives = true
        ..tries.add(StateError('no answer'));
      await open(tester);
      await send(tester, text: 'Asked for more');
      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      expect(find.text('Report sent.'), findsNothing);
      expect(canSend(tester), isFalse);

      await tapText(tester, 'Check report');
      expect(find.text('Report sent.'), findsOneWidget);
      expect(attempts.saved, 'sent');
      expect(server.texts, hasLength(1));
    });

    testWidgets('no answer and it did not arrive: it can be sent again', (
      tester,
    ) async {
      server
        ..held = 2
        ..tries.addAll([StateError('no answer'), null]);
      await open(tester);
      await send(tester, text: 'Asked for more');
      server.countError = StateError('offline');
      await tapText(tester, 'Check report');
      expect(find.textContaining('Still could not confirm.'), findsOneWidget);
      expect(canSend(tester), isFalse);

      server.countError = null;
      await tapText(tester, 'Check report');
      expectNothingSent();
      expect(canSend(tester), isTrue);
      await send(tester);
      expect(find.text('Report sent.'), findsOneWidget);
      expect(server.texts, ['Asked for more', 'Asked for more']);
    });

    testWidgets('an unconfirmed report is checked when the form opens', (
      tester,
    ) async {
      attempts.saved = 'unconfirmed:1';
      server.held = 2;
      await open(tester);
      expect(find.text('Report sent.'), findsOneWidget);
      expect(attempts.saved, 'sent');
    });

    testWidgets('one that never arrived leaves the form free', (tester) async {
      attempts.saved = 'unconfirmed:1';
      server
        ..held = 1
        ..tries.add(null);
      await open(tester);
      expect(find.text('Report sent.'), findsNothing);
      expect(attempts.saved, isNull);
      await send(tester, text: 'Asked for more');
      expect(find.text('Report sent.'), findsOneWidget);
    });

    testWidgets('one that cannot be checked yet offers to check again', (
      tester,
    ) async {
      attempts.saved = 'unconfirmed:0';
      server
        ..held = 1
        ..countError = StateError('offline');
      await open(tester);
      expect(find.textContaining('could not confirm.'), findsOneWidget);
      server.countError = null;
      await tapText(tester, 'Check report');
      expect(find.text('Report sent.'), findsOneWidget);
    });

    testWidgets('the texts are in Urdu in the Urdu app', (tester) async {
      attempts.saved = 'unconfirmed:0';
      server.countError = StateError('offline');
      await open(tester, locale: const Locale('ur'));
      expect(find.textContaining('اب بھی تصدیق نہیں ہو سکی۔'), findsOneWidget);
      expect(find.text('شکایت چیک کریں'), findsOneWidget);
    });

    group('and after a report was sent,', () {
      const waits =
          'You can send another report about this lawyer once the admin has '
          'closed this one.';
      const notChecked =
          'Could not check whether the admin has closed this report. Check '
          'your connection, then check the report again.';
      setUp(() => attempts.saved = 'sent');

      testWidgets('the form stays closed while the admin still has it', (
        tester,
      ) async {
        server.open = true;
        await open(tester);
        await tapText(tester, 'Other');

        expect(find.text('Report sent.'), findsOneWidget);
        expect(find.text(waits), findsOneWidget);
        expect(canSend(tester), isFalse);
        expect(attempts.saved, 'sent');
      });

      testWidgets('it is free again once the admin has closed it', (
        tester,
      ) async {
        server
          ..held = 1
          ..tries.add(null);
        await open(tester);

        expect(find.text('Report sent.'), findsNothing);
        expect(attempts.saved, isNull);
        await send(tester, text: 'It happened again');
        expect(server.texts, ['It happened again']);
        expect(find.text('Report sent.'), findsOneWidget);
        expect(find.text(waits), findsOneWidget);
      });

      testWidgets('it stays closed without an answer, and can check again', (
        tester,
      ) async {
        server.openError = StateError('offline');
        await open(tester);
        await tapText(tester, 'Other');
        expect(find.text('Report sent.'), findsOneWidget);
        expect(find.text(notChecked), findsOneWidget);
        expect(canSend(tester), isFalse);
        expect(attempts.saved, 'sent');

        server.openError = null;
        await tapText(tester, 'Check report');
        expect(find.text(notChecked), findsNothing);
        expect(find.text('Report sent.'), findsNothing);
        await tapText(tester, 'Other');
        expect(canSend(tester), isTrue);
      });

      testWidgets('the Urdu app says so in Urdu', (tester) async {
        server.open = true;
        await open(tester, locale: const Locale('ur'));
        expect(
          find.text(
            'جب منتظم یہ شکایت بند کر دے گا تو آپ اس وکیل کی دوسری شکایت بھیج سکیں گے۔',
          ),
          findsOneWidget,
        );
      });
    });
  });
}
