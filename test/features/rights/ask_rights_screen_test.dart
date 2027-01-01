import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/haq_spine.dart';
import 'package:haqsathi/app/widgets/not_government_notice.dart';
import 'package:haqsathi/core/platform/speech_input.dart';
import 'package:haqsathi/core/text/mid_dot.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/rights/data/article_review_repository.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/data/phone_read_aloud.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:haqsathi/features/rights/domain/article_review.dart';
import 'package:haqsathi/features/rights/domain/read_aloud.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/article_sheet.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';
import 'package:haqsathi/features/rights/presentation/bookshelf.dart';
import 'package:haqsathi/features/rights/presentation/request_article.dart';
import 'package:haqsathi/features/rights/presentation/rights_book.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/content_files.dart';
import '../../support/fake_phone.dart';
import '../../support/fake_questions.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

const _arrest = RightsArticle(
  no: '10',
  title: 'Safeguards on arrest and detention',
  category: 'police',
  keywords: ['arrest', 'police'],
  simpleEn: 'You must be told why you are arrested.',
  simpleUr: 'گرفتاری پر آپ کو وجہ بتانا لازمی ہے۔',
  official: '(1) Synthetic exact text.\n(2) Its second clause.',
  pdfPage: 30,
);

const _privacy = RightsArticle(
  no: '14',
  title: 'Privacy and dignity',
  category: 'police',
  keywords: ['privacy', 'police'],
  simpleEn: 'Your home and dignity are protected.',
  simpleUr: 'آپ کا گھر اور وقار محفوظ ہے۔',
);

RightsArticle _other(String no, {List<String> keywords = const []}) =>
    RightsArticle(
      no: no,
      title: 'Synthetic article $no',
      category: 'police',
      keywords: keywords,
      simpleEn: 'Synthetic summary $no.',
      simpleUr: 'مصنوعی خلاصہ۔',
    );

class FakeRights implements RightsContentRepository {
  Completer<List<RightsArticle>>? pending;
  Object? error;
  List<RightsArticle> items = [_other('9'), _arrest, _privacy, _other('25')];
  int calls = 0;

  @override
  Future<List<RightsArticle>> articles() async {
    calls++;
    if (error case final failure?) throw failure;
    return pending == null ? items : pending!.future;
  }
}

class FakeReviews implements ArticleReviewRepository {
  final reviews = <ArticleReview>[];

  @override
  Future<List<ArticleReview>?> onPhone() async => null;

  @override
  Future<List<ArticleReview>> load() async => reviews;
}

class FakeReader implements ReadAloud {
  ReadStart answer = ReadStart.started;
  final read_ = <({String text, bool urdu})>[];
  void Function(bool failed)? end;
  int stops = 0;

  @override
  Future<ReadStart> read(
    String text, {
    required bool urdu,
    required void Function(bool failed) onEnd,
  }) async {
    read_.add((text: text, urdu: urdu));
    end = onEnd;
    return answer;
  }

  @override
  Future<void> stop() async => stops++;
}

void main() {
  late FakeReader reader;
  late FakeQuestions questions;
  late FakeReviews reviews;
  late FakeSpeech speech;
  late FakeCitizenSession auth;
  late FakeRights repo;

  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeRights();
    questions = FakeQuestions();
    reviews = FakeReviews();
    speech = FakeSpeech();
    reader = FakeReader();
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    bool urdu = false,
    bool drafts = true,
    bool online = true,
    bool dark = false,
  }) => pumpFeature(
    tester,
    screen: const AskRightsScreen(),
    locale: Locale(urdu ? 'ur' : 'en'),
    dark: dark,
    overrides: [
      ...signedInOverrides(auth),
      rightsContentRepositoryProvider.overrideWithValue(repo),
      questionRepositoryProvider.overrideWithValue(questions),
      articleReviewRepositoryProvider.overrideWithValue(reviews),
      speechInputProvider.overrideWithValue(speech),
      onlineStatusProvider.overrideWith((ref) => Stream.value(online)),
      readAloudProvider.overrideWithValue(reader),
      rightsAreDraftsProvider.overrideWithValue(drafts),
    ],
  );

  Future<void> ask(WidgetTester tester, String question) async {
    await tester.enterText(find.byType(TextField), question);
    // The page scrolls to the field first, and takes no taps meanwhile.
    await tester.pump(const Duration(milliseconds: 500));
    await tapText(tester, 'Find my rights');
  }

  /// The book that lies open, or null.
  String? open(WidgetTester tester) => tester
      .widgetList<RightsBook>(find.byType(RightsBook))
      .firstOrNull
      ?.article
      .no;

  /// The books that stand a little out of the shelf.
  List<String> raised(WidgetTester tester) => [
    for (final book in tester.widgetList<ShelfBook>(find.byType(ShelfBook)))
      if (book.raised) book.article.no,
  ];

  Finder book(String no) => find.byWidgetPredicate(
    (widget) => widget is ShelfBook && widget.article.no == no,
  );

  /// Takes a book out of the shelf and waits until it is open.
  Future<void> take(WidgetTester tester, String no) async {
    await tester.ensureVisible(book(no));
    await tester.pump();
    await tester.tap(book(no));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
  }

  double top(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  testWidgets('has the parts of the design in its order', (tester) async {
    await start(tester);
    final parts = [
      find.text('Police stopped or arrested someone?'),
      find.text('What happened?'),
      find.byType(TextField),
      find.text('Find my rights'),
      find.text('Browse by article'),
      find.widgetWithText(HaqSpine, '10'),
      find.text('Type or speak what happened. The right book opens here.'),
    ];
    for (final (index, part) in parts.indexed) {
      expect(part, findsOneWidget, reason: '$index $part');
      if (index > 0) {
        expect(
          top(tester, part),
          greaterThan(top(tester, parts[index - 1])),
          reason: '$index $part',
        );
      }
    }
    // In the field.
    expect(
      tester.getCenter(find.byTooltip('Speak')).dy,
      moreOrLessEquals(tester.getCenter(find.byType(TextField)).dy, epsilon: 6),
    );
    // No book is open before a question, and nothing was asked.
    expect(open(tester), isNull);
    expect(find.text('Listen'), findsNothing);
    expect(questions.questions, isEmpty);
    // What the design does not have.
    expect(find.text('Find a lawyer'), findsNothing);
    expect(find.byType(NotGovernmentNotice), findsNothing);
    expect(find.text('Draft, not yet legally reviewed'), findsNothing);
  });

  testWidgets('the red button opens the guide', (tester) async {
    await start(tester);
    final button = find.text('Police stopped or arrested someone?');
    expect(
      tester.getSemantics(button),
      isSemantics(
        label: 'Police stopped or arrested someone?',
        hint: 'Opens your rights, the family alert and the helplines',
        isButton: true,
        hasTapAction: true,
      ),
    );
    await tapText(tester, 'Police stopped or arrested someone?');
    expect(find.text('STUB $citizenEmergencyPath'), findsOneWidget);
  });

  group('a question', () {
    testWidgets('opens the book that fits best, and is saved', (tester) async {
      await start(tester);
      await ask(tester, 'The police broke my privacy');

      // Two words for Article 14, one for Article 10.
      expect(open(tester), '14');
      expect(raised(tester), ['10']);
      expect(find.text('See also:'), findsOneWidget);
      final saved = questions.questions.single;
      expect(saved.text, 'The police broke my privacy');
      expect(saved.articles, ['14', '10']);
      expect(questions.owner, 'first');
      expect(
        DateTime.now().difference(saved.askedAt).inMinutes,
        lessThanOrEqualTo(1),
      );
    });

    testWidgets('shows three articles at most', (tester) async {
      repo.items = [
        for (final no in ['9', '10', '13', '14', '15'])
          _other(no, keywords: ['police']),
      ];
      await start(tester);
      await ask(tester, 'police');
      expect(open(tester), '9');
      expect(raised(tester), ['10', '13']);
      expect(questions.questions.single.articles, ['9', '10', '13']);

      // The others are a tap away.
      await tester.ensureVisible(find.widgetWithText(TextButton, '13'));
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, '13'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(open(tester), '13');
      expect(raised(tester), isEmpty);
      // Reading another article is not a question.
      expect(questions.questions, hasLength(1));
    });

    testWidgets('can be sent with the keyboard too', (tester) async {
      await start(tester);
      await tester.enterText(find.byType(TextField), 'privacy');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);
      expect(open(tester), '14');
      expect(questions.questions, hasLength(1));
    });

    testWidgets('without a match says so and is saved', (tester) async {
      await start(tester);
      await ask(tester, 'zzzz-no-such-word');
      expect(find.text('No article matches'), findsOneWidget);
      expect(find.textContaining('such as "arrest"'), findsOneWidget);
      expect(open(tester), isNull);
      expect(questions.questions.single.articles, isEmpty);

      // The books are still there.
      await take(tester, '14');
      expect(open(tester), '14');
      expect(find.text('No article matches'), findsNothing);

      // The open one goes back when nothing fits.
      await ask(tester, 'zzzz-no-such-word');
      expect(open(tester), isNull);
      expect(find.text('No article matches'), findsOneWidget);
    });

    testWidgets('that is empty asks for words', (tester) async {
      await start(tester);
      await tapText(tester, 'Find my rights');
      expect(find.text('Write or say what happened first.'), findsOneWidget);
      expect(questions.questions, isEmpty);

      // Who begins to write has read it.
      await tester.enterText(find.byType(TextField), 'p');
      await tester.pump();
      expect(find.text('Write or say what happened first.'), findsNothing);
    });

    testWidgets('that is only a number is a look at that article', (
      tester,
    ) async {
      await start(tester);
      for (final number in ['14', 'Article 14', 'art. 14']) {
        await ask(tester, number);
        // Until the book lies open.
        await tester.pump(const Duration(seconds: 2));
        expect(open(tester), '14', reason: number);
        expect(raised(tester), isEmpty, reason: number);
      }
      expect(questions.questions, isEmpty);
    });

    testWidgets('of a guest is not saved', (tester) async {
      auth.signedIn = false;
      questions.onPhone = 'somebody else';
      await start(tester);
      await ask(tester, 'privacy');
      expect(open(tester), '14');
      expect(questions.questions, isEmpty);
    });

    testWidgets('of a lawyer is not saved', (tester) async {
      auth.status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
      await start(tester);
      await ask(tester, 'privacy');
      expect(questions.questions, isEmpty);
    });
  });

  group('the keyboard', () {
    testWidgets('does not come back when the full article is closed', (
      tester,
    ) async {
      await start(tester);
      await ask(tester, 'arrest');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.testTextInput.isVisible, isFalse);

      await tapText(tester, 'Full article');
      await tester.pump(const Duration(seconds: 1));
      await tapText(tester, 'Close');
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Keywords'), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('leaves its room to a book that is taken', (tester) async {
      await start(tester);
      await tester.enterText(find.byType(TextField), 'arr');
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.testTextInput.isVisible, isTrue);

      await take(tester, '9');
      expect(open(tester), '9');
      expect(tester.testTextInput.isVisible, isFalse);
    });
  });

  group('Speak', () {
    testWidgets('opens the book by itself', (tester) async {
      speech.words = 'They looked into my phone, privacy';
      await start(tester);
      await tester.tap(find.byTooltip('Speak'));
      await settle(tester);
      expect(speech.asked, [false]);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'They looked into my phone, privacy',
      );
      // Nobody has to press another button.
      expect(open(tester), '14');
      expect(
        questions.questions.single.text,
        'They looked into my phone, privacy',
      );
    });

    testWidgets('listens in the language of the app', (tester) async {
      speech.words = 'گرفتاری';
      await start(tester, urdu: true);
      await tester.tap(find.byTooltip('بولیں'));
      await settle(tester);
      expect(speech.asked, [true]);
    });

    testWidgets('keeps what was written when nothing was said', (tester) async {
      await start(tester);
      await tester.enterText(find.byType(TextField), 'Written before');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byTooltip('Speak'));
      await settle(tester);
      expect(find.text('Written before'), findsOneWidget);
      expect(open(tester), isNull);
      expect(questions.questions, isEmpty);
    });

    testWidgets('says when the phone cannot do it', (tester) async {
      speech.unavailable = true;
      await start(tester);
      await tester.tap(find.byTooltip('Speak'));
      await settle(tester);
      expect(
        find.textContaining('This phone cannot turn speech into text'),
        findsOneWidget,
      );
      await ask(tester, 'privacy');
      expect(
        find.textContaining('This phone cannot turn speech into text'),
        findsNothing,
      );
    });
  });

  group('on a small phone, with all the articles,', () {
    Future<void> small(WidgetTester tester) async {
      repo.items = [
        for (var no = 8; no <= 28; no++)
          switch (no) {
            10 => _arrest,
            14 => _privacy,
            _ => _other('$no'),
          },
      ];
      await start(tester);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await settle(tester);
    }

    // Where the bottom tabs begin.
    double tabs(WidgetTester tester) => top(tester, find.byType(NavigationBar));

    testWidgets('the question and its button are on the first screen', (
      tester,
    ) async {
      await small(tester);
      expect(
        tester.getBottomLeft(find.text('Find my rights')).dy,
        lessThan(tabs(tester)),
      );
    });

    testWidgets('all of them stand on the shelf, which scrolls sideways', (
      tester,
    ) async {
      await small(tester);
      expect(find.byType(ShelfBook), findsNWidgets(21));
      expect(
        tester.getTopLeft(book('28')).dx,
        greaterThan(tester.view.physicalSize.width),
      );
      await tester.ensureVisible(book('8'));
      await tester.pump();
      await tester.drag(book('8'), const Offset(-900, 0));
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.getTopRight(book('28')).dx,
        lessThanOrEqualTo(tester.view.physicalSize.width),
      );
    });

    testWidgets('the book that fits is seen while somebody types', (
      tester,
    ) async {
      repo.items = [
        for (var no = 8; no <= 28; no++)
          _other('$no', keywords: [if (no == 27) 'promotion']),
      ];
      await start(tester);
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'promotion');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 1));
      expect(raised(tester), ['27']);
      final place = tester.getRect(book('27'));
      expect(place.left, greaterThanOrEqualTo(0));
      expect(place.right, lessThanOrEqualTo(360));
    });

    testWidgets('the book of an answer is brought into view', (tester) async {
      await small(tester);
      await ask(tester, 'privacy');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      final shown = tester.getRect(find.byType(RightsBook));
      expect(shown.top, greaterThan(0));
      expect(shown.top, lessThan(260));
      // And its place on the shelf.
      final place = tester.getRect(book('14'));
      expect(place.left, greaterThanOrEqualTo(0));
      expect(place.right, lessThanOrEqualTo(360));
    });

    testWidgets('a book far along the shelf is brought into view first', (
      tester,
    ) async {
      repo.items = [
        for (var no = 8; no <= 28; no++)
          _other('$no', keywords: [if (no == 27) 'promotion']),
      ];
      await start(tester);
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);
      await settle(tester);
      await ask(tester, 'promotion');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(open(tester), '27');
      final place = tester.getRect(book('27'));
      expect(place.left, greaterThanOrEqualTo(0));
      expect(place.right, lessThanOrEqualTo(360));
    });
  });

  group('the articles', () {
    testWidgets('load with a sentence that says so', (tester) async {
      repo.pending = Completer<List<RightsArticle>>();
      await start(tester);
      expect(find.text('Loading articles…'), findsOneWidget);
      expect(
        find.textContaining('read your rights while you wait'),
        findsNothing,
      );
      // The question can be written meanwhile, and is answered afterwards.
      await tester.enterText(find.byType(TextField), 'privacy');
      repo.pending!.complete(repo.items);
      await settle(tester);
      await tapText(tester, 'Find my rights');
      expect(open(tester), '14');
    });

    testWidgets('that are not there are said', (tester) async {
      repo.items = const [];
      await start(tester);
      expect(find.text('No articles yet'), findsOneWidget);
      expect(find.text('Browse by article'), findsNothing);
      expect(find.byType(Bookshelf), findsNothing);
    });

    testWidgets('that cannot be loaded offer another try', (tester) async {
      repo.error = StateError('storage');
      await start(tester);
      expect(find.text('Rights could not be loaded'), findsOneWidget);
      repo.error = null;
      await tapText(tester, 'Try again');
      expect(repo.calls, 2);
      expect(find.byType(ShelfBook), findsNWidgets(4));
    });

    test('parse from the draft file in debug builds', () async {
      // flutter test runs with kDebugMode true, so the real asset is loaded.
      final articles = await BundledRightsContentRepository(
        bundle: ContentFiles(),
      ).articles();

      expect(articles, isNotEmpty);
      expect(articles.map((a) => a.no), contains('10'));
      expect(articles.every((a) => a.simpleUr.isNotEmpty), isTrue);
    });
  });

  group('an open book', () {
    testWidgets('has English on the left page and Urdu on the right one, in '
        'both languages of the app', (tester) async {
      for (final urdu in [false, true]) {
        await start(tester, urdu: urdu);
        await take(tester, '10');
        final middle = tester.getCenter(find.byType(RightsBook)).dx;
        for (final (text, left) in [
          ('Article 10', true),
          (_arrest.title, true),
          (_arrest.simpleEn, true),
          ('آرٹیکل 10', false),
          (_arrest.simpleUr, false),
        ]) {
          final place = tester.getRect(find.text(text));
          expect(
            left ? place.right : place.left,
            left ? lessThan(middle) : greaterThan(middle),
            reason: '$text in ${urdu ? 'Urdu' : 'English'}',
          );
        }
        expect(
          tester.widget<Text>(find.text(_arrest.simpleUr)).textDirection,
          TextDirection.rtl,
        );
        expect(
          tester.widget<Text>(find.text(_arrest.simpleEn)).textDirection,
          TextDirection.ltr,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('is dark on paper in dark mode too', (tester) async {
      await start(tester, dark: true);
      await take(tester, '10');
      expect(
        tester.widget<Text>(find.text(_arrest.simpleEn)).style!.color,
        const Color(0xFF2B2618),
      );
    });

    testWidgets('leaves its place on the shelf empty', (tester) async {
      await start(tester);
      expect(tester.widget<ShelfBook>(book('10')).gone, isFalse);
      await take(tester, '10');
      expect(tester.widget<ShelfBook>(book('10')).gone, isTrue);
      await take(tester, '14');
      expect(tester.widget<ShelfBook>(book('10')).gone, isFalse);
      expect(tester.widget<ShelfBook>(book('14')).gone, isTrue);
      expect(open(tester), '14');
      expect(questions.questions, isEmpty);
    });

    testWidgets('says "Reviewed" only for the text that was reviewed', (
      tester,
    ) async {
      await start(tester);
      await take(tester, '10');
      expect(find.text('Not reviewed yet'), findsOneWidget);
      expect(find.text('Reviewed summary'), findsNothing);

      reviews.reviews.add(
        ArticleReview(
          articleNo: '10',
          reviewer: 'Synthetic Reviewer',
          reviewedOn: DateTime(2027),
          textHash: articleTextHash(_arrest),
        ),
      );
      await tester.pumpWidget(const SizedBox());
      await start(tester);
      await take(tester, '10');
      expect(find.text('Reviewed summary'), findsOneWidget);
      expect(find.text('Not reviewed yet'), findsNothing);
      await tapText(tester, 'Full article');
      expect(find.text('Draft, not yet legally reviewed'), findsNothing);
    });

    testWidgets('opens the whole article with the button under it', (
      tester,
    ) async {
      await start(tester);
      await take(tester, '10');
      await tapText(tester, 'Full article');
      await tester.pump(const Duration(seconds: 1));

      // The summary is in the book and again in the open sheet.
      expect(find.text(_arrest.simpleEn), findsNWidgets(2));
      expect(find.text('Keywords'), findsOneWidget);
      expect(find.text('Draft, not yet legally reviewed'), findsOneWidget);
      expect(find.textContaining('Synthetic exact text'), findsNothing);

      await tapText(tester, 'Exact text');
      expect(find.text(_arrest.official), findsOneWidget);
      expect(
        find.text(
          'Source: Constitution of Pakistan, as amended up to the 27th '
          'Amendment, PDF page 30.',
        ),
        findsOneWidget,
      );
      // Reading is not asking.
      expect(questions.questions, isEmpty);
    });

    testWidgets('gives each language of the whole article its own lines', (
      tester,
    ) async {
      for (final urdu in [false, true]) {
        await start(tester, urdu: urdu);
        await take(tester, '10');
        await tapText(tester, urdu ? 'مکمل آرٹیکل' : 'Full article');
        await tester.pump(const Duration(seconds: 1));
        double lines(String words) => tester
            .renderObject<RenderParagraph>(
              find.descendant(
                of: find.byType(ArticleSheet),
                matching: find.text(words),
              ),
            )
            .text
            .style!
            .height!;
        final app = urdu ? 'in the Urdu app' : 'in the English app';
        // Closer together, Urdu letters run into the next line.
        expect(lines(_arrest.simpleUr), greaterThan(1.6), reason: app);
        expect(lines(_arrest.simpleEn), lessThan(1.6), reason: app);
        // The titles are English in both.
        expect(
          lines('Art. ${_arrest.no}$midDot${_arrest.title}'),
          lessThan(1.6),
          reason: app,
        );

        await tapText(tester, urdu ? 'اصل متن' : 'Exact text');
        expect(lines(_arrest.official), lessThan(1.6), reason: app);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('leads a citizen to the lawyers, and the article is '
        'remembered for the request', (tester) async {
      await start(tester);
      await take(tester, '10');
      await tapText(tester, 'Full article');
      // The sheet slides up.
      await tester.pump(const Duration(seconds: 1));
      await tapText(tester, 'Talk to a lawyer about this');

      expect(find.text('STUB $lawyerDirectoryPath'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      expect(container.read(requestArticleProvider), '10');
    });

    testWidgets('does not offer that to a lawyer', (tester) async {
      auth.status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
      await start(tester);
      await take(tester, '10');
      await tapText(tester, 'Full article');

      expect(find.text('Keywords'), findsOneWidget);
      expect(find.text('Talk to a lawyer about this'), findsNothing);
    });
  });

  group('a release build', () {
    testWidgets('says clearly that no article is reviewed yet', (tester) async {
      repo.items = const [];
      await start(tester, drafts: false);

      expect(find.text('No reviewed articles yet'), findsOneWidget);
      expect(find.textContaining('waiting for legal review'), findsOneWidget);
      // What does not depend on the articles stays.
      expect(find.text('Police stopped or arrested someone?'), findsOneWidget);
    });

    testWidgets('says it in Urdu', (tester) async {
      repo.items = const [];
      await start(tester, drafts: false, urdu: true);

      expect(find.text('ابھی کوئی جائزہ شدہ آرٹیکل نہیں'), findsOneWidget);
    });
  });

  group('Listen', () {
    Future<void> openArticle(WidgetTester tester, {bool urdu = false}) async {
      await start(tester, urdu: urdu);
      await take(tester, '10');
    }

    Future<void> tap(WidgetTester tester, String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    testWidgets('reads the summary in the app language', (tester) async {
      await openArticle(tester);
      await tap(tester, 'Listen');
      expect(reader.read_, [(text: _arrest.simpleEn, urdu: false)]);
      expect(find.text('Stop'), findsOneWidget);
    });

    testWidgets('reads the Urdu summary in Urdu', (tester) async {
      await openArticle(tester, urdu: true);
      await tap(tester, 'سنیں');
      expect(reader.read_, [(text: _arrest.simpleUr, urdu: true)]);
      expect(find.text('روکیں'), findsOneWidget);
    });

    testWidgets('can be stopped, and ends by itself', (tester) async {
      await openArticle(tester);
      await tap(tester, 'Listen');
      await tap(tester, 'Stop');
      expect(reader.stops, 1);
      expect(find.text('Listen'), findsOneWidget);

      await tap(tester, 'Listen');
      reader.end!(false);
      await tester.pumpAndSettle();
      expect(find.text('Listen'), findsOneWidget);
    });

    testWidgets('stops when another article is shown or the page is left', (
      tester,
    ) async {
      await openArticle(tester);
      await tap(tester, 'Listen');
      await take(tester, '14');
      expect(reader.stops, 1);
      expect(find.text('Listen'), findsOneWidget);

      await tap(tester, 'Listen');
      expect(reader.read_.last.text, _privacy.simpleEn);
      await tap(tester, 'Police stopped or arrested someone?');
      expect(reader.stops, 2);
    });

    testWidgets('says clearly that there is no Urdu voice', (tester) async {
      reader.answer = ReadStart.noVoice;
      await openArticle(tester, urdu: true);
      await tap(tester, 'سنیں');
      expect(
        find.textContaining('اس فون میں اردو آواز موجود نہیں'),
        findsOneWidget,
      );
      expect(find.text('سنیں'), findsOneWidget);
    });

    testWidgets('says when the phone has no English voice', (tester) async {
      reader.answer = ReadStart.noVoice;
      await openArticle(tester);
      await tap(tester, 'Listen');
      expect(
        find.textContaining('This phone has no English voice'),
        findsOneWidget,
      );
    });

    testWidgets('says when the summary could not be read', (tester) async {
      reader.answer = ReadStart.failed;
      await openArticle(tester);
      await tap(tester, 'Listen');
      expect(find.textContaining('could not be read aloud'), findsOneWidget);

      reader.answer = ReadStart.started;
      await tap(tester, 'Listen');
      expect(find.textContaining('could not be read aloud'), findsNothing);
      reader.end!(true);
      await tester.pumpAndSettle();
      expect(find.textContaining('could not be read aloud'), findsOneWidget);
    });
  });
}
