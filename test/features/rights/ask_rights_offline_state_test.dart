import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/content_files.dart';
import '../../support/fake_questions.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

const _title = 'You are offline';
const _banner =
    'Rights and the Emergency guide still work. '
    'Lawyer search needs internet.';
const _sync = 'Your history and requests sync when you are back online.';

/// Screen 22, with the app's own articles as a debug build has them.
void main() {
  late FakeCitizenSession auth;
  late FakeQuestions questions;

  setUp(() {
    auth = FakeCitizenSession();
    questions = FakeQuestions()..offline = true;
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    bool online = false,
    Locale locale = const Locale('en'),
  }) => pumpFeature(
    tester,
    screen: const AskRightsScreen(),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      questionRepositoryProvider.overrideWithValue(questions),
      rightsContentRepositoryProvider.overrideWithValue(
        BundledRightsContentRepository(bundle: ContentFiles()),
      ),
      onlineStatusProvider.overrideWith((ref) => Stream.value(online)),
    ],
  );

  testWidgets('has the parts of the design in its order', (tester) async {
    await start(tester);
    final parts = [
      find.text(_title),
      find.text(_banner),
      find.byType(TextField),
      find.text('Article 10\u00A0· Safeguards on arrest and detention'),
      find.text('Works offline\u00A0· not reviewed yet'),
      find.text('Find a lawyer (needs internet)'),
      find.text(_sync),
      find.text('Works offline'),
      find.text('Articles 8 to 28 with simple summaries'),
      find.text('Emergency guide and family alert'),
      find.text('Your saved history'),
      find.text('Needs internet'),
      find.text('Lawyer search and requests'),
      find.text('Updates on your case'),
    ];
    var last = double.negativeInfinity;
    for (final part in parts) {
      expect(part, findsOneWidget, reason: '$part');
      final top = tester.getTopLeft(part).dy;
      expect(top, greaterThan(last), reason: '$part');
      last = top;
    }
    expect(find.text('Stored'), findsOneWidget);
    // There is no AI in the app.
    expect(find.textContaining('AI'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Find a lawyer (needs internet)'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('online none of it is there', (tester) async {
    await start(tester, online: true);
    for (final text in [
      _title,
      _banner,
      'Stored',
      'Find a lawyer (needs internet)',
      _sync,
      'Works offline',
      'Needs internet',
    ]) {
      expect(find.text(text), findsNothing, reason: text);
    }
  });

  testWidgets('a question is answered, and waits on the phone', (tester) async {
    await start(tester);
    await tester.enterText(find.byType(TextField), 'magistrate');
    await tapText(tester, 'Find my rights');

    expect(
      find.text('Article 10\u00A0· Safeguards on arrest and detention'),
      findsOneWidget,
    );
    final saved = questions.questions.single;
    expect((saved.text, saved.waits), ('magistrate', true));
    expect(saved.articles.first, '10');
  });

  testWidgets('a session that could not be renewed keeps the questions of its '
      'person', (tester) async {
    auth.statusError = StateError('no connection');
    questions.onPhone = 'first';
    await start(tester);
    await tester.enterText(find.byType(TextField), 'magistrate');
    await tapText(tester, 'Find my rights');
    expect(questions.owner, 'first');

    // Nobody knows whether this one is a citizen.
    questions
      ..onPhone = 'somebody else'
      ..questions.clear();
    await tapText(tester, 'Find my rights');
    expect(questions.questions, isEmpty);
  });

  testWidgets('a lawyer is not told about lawyers', (tester) async {
    auth.status = const AccountStatus(
      role: AccountRole.lawyer,
      isActive: true,
      lawyerStatus: LawyerApplicationStatus.verified,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
    await start(tester);
    expect(find.text(_banner), findsOneWidget);
    expect(find.text('Find a lawyer (needs internet)'), findsNothing);
    expect(find.text(_sync), findsNothing);
  });

  testWidgets('all of it is there in Urdu', (tester) async {
    await start(tester, locale: const Locale('ur'));
    for (final text in [
      'آپ آف لائن ہیں',
      'حقوق اور ایمرجنسی گائیڈ پھر بھی کام کرتے ہیں۔ '
          'وکیل کی تلاش کے لیے انٹرنیٹ چاہیے۔',
      'محفوظ',
      'وکیل تلاش کریں (انٹرنیٹ چاہیے)',
      'انٹرنیٹ کے بغیر چلتا ہے',
      'آپ کا محفوظ تاریخچہ',
      'انٹرنیٹ چاہیے',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });
}
