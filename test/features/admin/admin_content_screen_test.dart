import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/admin/domain/admin_content.dart';
import 'package:haqsathi/features/admin/presentation/admin_content_screen.dart';
import 'package:haqsathi/features/emergency/presentation/helplines_provider.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/domain/article_review.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/article_reviews_provider.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_admin_content.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

const _article = RightsArticle(
  no: '10',
  title: 'Synthetic title',
  category: 'police',
  keywords: ['arrest'],
  simpleEn: 'Synthetic summary.',
  simpleUr: 'مصنوعی خلاصہ۔',
);

class _Rights implements RightsContentRepository {
  @override
  Future<List<RightsArticle>> articles() async => const [_article];
}

ArticleReview _review({String? hash}) => ArticleReview(
  articleNo: '10',
  reviewer: 'Synthetic Reviewer',
  reviewedOn: DateTime(2026, 9, 14),
  textHash: hash ?? articleTextHash(_article),
);

/// The Content tab: the helplines, and who reviewed which article.
void main() {
  late FakeCitizenSession auth;
  late FakeAdminContent content;
  setUp(() {
    auth = FakeCitizenSession();
    content = FakeAdminContent();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester) => pumpFeature(
    tester,
    screen: const AdminContentScreen(),
    overrides: [
      ...signedInOverrides(auth),
      rightsContentRepositoryProvider.overrideWithValue(_Rights()),
      ...content.overrides,
    ],
  );

  /// Presses [text] and waits for what opens, closes or loads.
  Future<void> press(WidgetTester tester, String text) async {
    await tapText(tester, text);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextFormField),
  );

  Future<void> write(WidgetTester tester, String label, String text) async {
    await tester.enterText(field(label), text);
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('a helpline is added once every field is right', (tester) async {
    await start(tester);
    expect(find.text('Ministry of Human Rights'), findsOneWidget);
    await press(tester, 'Add a helpline');
    await press(tester, 'Save');
    // Both names, the number and the page; the place is filled in.
    expect(find.text('Fill in this field.'), findsNWidgets(4));

    await write(tester, 'Name in English', 'Synthetic line');
    await write(tester, 'Name in Urdu', 'مصنوعی لائن');
    await write(tester, 'Number', 'call us');
    await write(tester, 'Official page (https://…)', 'http://example.org');
    await write(tester, 'Note in English (optional)', 'Synthetic note.');
    await press(tester, 'Save');
    expect(find.textContaining('Only digits'), findsOneWidget);
    expect(find.textContaining('It starts with https://'), findsOneWidget);
    expect(
      find.textContaining('in both languages or in none'),
      findsNWidgets(2),
    );
    expect(content.done, isEmpty);

    await write(tester, 'Number', '0800-123');
    await write(tester, 'Official page (https://…)', 'https://example.org');
    await write(tester, 'Note in English (optional)', '');
    await press(tester, 'Save');

    expect(content.done, ['add Synthetic line']);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('Saved.'), findsOneWidget);
    expect(find.text('Synthetic line'), findsOneWidget);
  });

  testWidgets('a helpline is changed, and removed after a question', (
    tester,
  ) async {
    await start(tester);
    await press(tester, 'Police emergency');
    await write(tester, 'Number', '16');
    await press(tester, 'Save');
    expect(content.done, ['change Police emergency']);
    expect(find.text(isolated('16')), findsOneWidget);

    await press(tester, 'Police emergency');
    await press(tester, 'Remove');
    expect(find.textContaining('no longer shows it'), findsOneWidget);
    expect(content.done, hasLength(1));
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await press(tester, 'Helplines');
    expect(content.done.last, 'remove police');
    expect(find.text('Police emergency'), findsNothing);
  });

  testWidgets('what was not saved stays in the fields', (tester) async {
    await start(tester);
    for (final (problem, message) in const [
      (ContentProblem.invalid, 'The server did not accept this.'),
      (ContentProblem.notDone, 'Not confirmed.'),
    ]) {
      content.problem = problem;
      await press(tester, 'Police emergency');
      await write(tester, 'Number', '17');
      await press(tester, 'Save');
      expect(find.textContaining(message), findsOneWidget);
      expect(find.text('17'), findsOneWidget);
      expect(find.textContaining('Saved.'), findsNothing);

      // Leaving asks first.
      await press(tester, 'Cancel');
      expect(find.byType(AlertDialog), findsNWidgets(2));
      await press(tester, 'Discard');
      expect(find.byType(AlertDialog), findsNothing);
    }
  });

  testWidgets('a page below that shows it reads the change too', (
    tester,
  ) async {
    await start(tester);
    // As the Emergency Guide and an article do.
    final app = ProviderScope.containerOf(
      tester.element(find.byType(AdminContentScreen)),
    );
    addTearDown(app.listen(helplinesProvider, (_, _) {}).close);
    addTearDown(app.listen(articleReviewsProvider, (_, _) {}).close);

    await press(tester, 'Police emergency');
    await write(tester, 'Number', '16');
    await press(tester, 'Save');
    expect(
      app.read(helplinesProvider).map((line) => line.phone),
      contains('16'),
    );

    await press(tester, 'Article 10 (${isolated('Synthetic title')})');
    await tester.enterText(find.byType(TextField), 'Synthetic Reviewer');
    await tester.pump(const Duration(milliseconds: 500));
    await press(tester, 'This person is a lawyer and has read both summaries.');
    await press(tester, 'Save');
    expect(app.read(articleReviewsProvider).keys, ['10']);

    await press(tester, 'Article 10 (${isolated('Synthetic title')})');
    await press(tester, 'Remove the review');
    expect(app.read(articleReviewsProvider), isEmpty);
  });

  testWidgets('a review needs a name and the confirmation', (tester) async {
    await start(tester);
    expect(find.text('Not reviewed'), findsOneWidget);
    await press(tester, 'Article 10 (${isolated('Synthetic title')})');
    // What was reviewed can be read here.
    expect(find.text('Synthetic summary.'), findsOneWidget);
    expect(find.text('مصنوعی خلاصہ۔'), findsOneWidget);
    // Its letters need higher lines than English ones, in an English app too.
    expect(
      tester
          .renderObject<RenderParagraph>(find.text('مصنوعی خلاصہ۔'))
          .text
          .style!
          .height,
      greaterThan(1.6),
    );

    await press(tester, 'Save');
    expect(find.text('Fill in this field.'), findsOneWidget);
    expect(find.text('Confirm this first.'), findsOneWidget);
    expect(content.done, isEmpty);

    await tester.enterText(find.byType(TextField), 'Synthetic Reviewer');
    await tester.pump(const Duration(milliseconds: 500));
    await press(tester, 'This person is a lawyer and has read both summaries.');
    await press(tester, 'Save');

    expect(content.done, ['review 10 by Synthetic Reviewer']);
    expect(content.reviews.single.textHash, articleTextHash(_article));
    expect(find.text('Reviewed'), findsOneWidget);
    expect(find.textContaining('Synthetic Reviewer'), findsOneWidget);
  });

  testWidgets('a review is removed', (tester) async {
    content.reviews = [_review()];
    await start(tester);
    expect(find.text('Reviewed'), findsOneWidget);
    await press(tester, 'Article 10 (${isolated('Synthetic title')})');
    await press(tester, 'Remove the review');
    expect(content.done, ['remove review 10']);
    expect(find.text('Not reviewed'), findsOneWidget);
  });

  testWidgets('a review of an older text no longer counts', (tester) async {
    content.reviews = [_review(hash: 'a' * 64)];
    await start(tester);
    expect(find.text('Not reviewed'), findsOneWidget);
    expect(find.text('The text changed after this review.'), findsOneWidget);
  });

  testWidgets('content that did not load can be loaded again', (tester) async {
    content.loadError = StateError('network');
    await start(tester);
    expect(find.text('The content could not be loaded.'), findsNWidgets(2));
    // Nothing can be added to a list that is not known.
    expect(find.text('Add a helpline'), findsNothing);

    content.loadError = null;
    await tester.tap(find.text('Try again').first);
    await settle(tester);
    expect(find.text('Ministry of Human Rights'), findsOneWidget);
  });
}
