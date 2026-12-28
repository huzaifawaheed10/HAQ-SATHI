import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/not_government_notice.dart';
import 'package:haqsathi/core/platform/speech_input.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/rights/data/article_review_repository.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/data/phone_read_aloud.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:haqsathi/features/rights/domain/article_review.dart';
import 'package:haqsathi/features/rights/domain/read_aloud.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';
import 'package:haqsathi/features/rights/presentation/request_article.dart';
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
  }) => pumpFeature(
    tester,
    screen: const AskRightsScreen(),
    locale: Locale(urdu ? 'ur' : 'en'),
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

  /// The titles of the articles on the cards, from top to bottom.
  List<String> cards(WidgetTester tester) =>
      [
        for (final article in repo.items)
          if (find.text(article.title).evaluate().isNotEmpty) article.title,
      ]..sort(
        (a, b) => tester
            .getTopLeft(find.text(a))
            .dy
            .compareTo(tester.getTopLeft(find.text(b)).dy),
      );

  double top(WidgetTester tester, Finder finder) =>
      tester.getTopLeft(finder).dy;

  testWidgets('has the parts of the design in its order', (tester) async {
    await start(tester);
    final parts = [
      find.text('Emergency: police stopped or arrested someone'),
      find.text('Open rights, family alert & helplines →'),
      find.byType(TextField),
      find.text('Find my rights'),
      find.text(_arrest.title),
      find.text('Constitution of Pakistan'),
      find.text(_arrest.simpleEn),
      find.text(_arrest.simpleUr),
      find.text('Listen'),
      find.text('Browse by article').first,
      find.widgetWithText(ChoiceChip, '10'),
      find.text('Browse by article').last,
      find.widgetWithText(ChoiceChip, 'Art. 10'),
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
    // Next to each other.
    expect(
      tester.getCenter(find.text('Speak')).dy,
      moreOrLessEquals(
        tester.getCenter(find.text('Find my rights')).dy,
        epsilon: 1,
      ),
    );
    // What the design does not have.
    expect(find.text('Find a lawyer'), findsNothing);
    expect(find.byType(NotGovernmentNotice), findsNothing);
    expect(find.text('Draft, not yet legally reviewed'), findsNothing);
  });

  testWidgets('starts with the article on arrest, as the design', (
    tester,
  ) async {
    await start(tester);
    expect(cards(tester), [_arrest.title]);
    expect(
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '10')).selected,
      isTrue,
    );
    expect(questions.questions, isEmpty);
  });

  testWidgets('the red card opens the guide', (tester) async {
    await start(tester);
    await tapText(tester, 'Emergency: police stopped or arrested someone');
    expect(find.text('STUB $citizenEmergencyPath'), findsOneWidget);
  });

  group('a question', () {
    testWidgets('shows what matches, the best first, and is saved', (
      tester,
    ) async {
      await start(tester);
      await ask(tester, 'The police broke my privacy');

      // Two words for Article 14, one for Article 10.
      expect(cards(tester), [_privacy.title, _arrest.title]);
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
      expect(cards(tester), hasLength(3));
      expect(questions.questions.single.articles, ['9', '10', '13']);
    });

    testWidgets('can be sent with the keyboard too', (tester) async {
      await start(tester);
      await tester.enterText(find.byType(TextField), 'privacy');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);
      expect(cards(tester), [_privacy.title]);
      expect(questions.questions, hasLength(1));
    });

    testWidgets('without a match says so and is saved', (tester) async {
      await start(tester);
      await ask(tester, 'zzzz-no-such-word');
      expect(find.text('No article matches'), findsOneWidget);
      expect(cards(tester), isEmpty);
      expect(questions.questions.single.articles, isEmpty);

      // The articles below are still there.
      await tapText(tester, 'Art. 14');
      expect(cards(tester), [_privacy.title]);
      expect(find.text('No article matches'), findsNothing);
    });

    testWidgets('that is empty asks for words', (tester) async {
      await start(tester);
      await tapText(tester, 'Find my rights');
      expect(find.text('Write or say what happened first.'), findsOneWidget);
      expect(questions.questions, isEmpty);

      await ask(tester, 'privacy');
      expect(find.text('Write or say what happened first.'), findsNothing);
    });

    testWidgets('that is only a number is a look at that article', (
      tester,
    ) async {
      await start(tester);
      for (final number in ['14', 'Article 14', 'art. 14']) {
        await ask(tester, number);
        expect(cards(tester), [_privacy.title], reason: number);
      }
      expect(questions.questions, isEmpty);
    });

    testWidgets('of a guest is not saved', (tester) async {
      auth.signedIn = false;
      questions.onPhone = 'somebody else';
      await start(tester);
      await ask(tester, 'privacy');
      expect(cards(tester), [_privacy.title]);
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

  group('Speak', () {
    testWidgets('puts the words into the field', (tester) async {
      speech.words = 'They looked into my phone, privacy';
      await start(tester);
      await tapText(tester, 'Speak');
      expect(speech.asked, [false]);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'They looked into my phone, privacy',
      );
      // Nothing is searched or saved before the person agrees.
      expect(questions.questions, isEmpty);

      await tapText(tester, 'Find my rights');
      expect(cards(tester), [_privacy.title]);
    });

    testWidgets('listens in the language of the app', (tester) async {
      speech.words = 'گرفتاری';
      await start(tester, urdu: true);
      await tapText(tester, 'بولیں');
      expect(speech.asked, [true]);
    });

    testWidgets('keeps what was written when nothing was said', (tester) async {
      await start(tester);
      await tester.enterText(find.byType(TextField), 'Written before');
      await tapText(tester, 'Speak');
      expect(find.text('Written before'), findsOneWidget);
    });

    testWidgets('says when the phone cannot do it', (tester) async {
      speech.unavailable = true;
      await start(tester);
      await tapText(tester, 'Speak');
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
    Future<void> open(WidgetTester tester) async {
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
      await open(tester);
      expect(
        tester.getBottomLeft(find.text('Find my rights')).dy,
        lessThan(tabs(tester)),
      );
    });

    testWidgets('the answer comes right after the question', (tester) async {
      await open(tester);
      await ask(tester, 'privacy');
      expect(
        top(tester, find.text(_privacy.title)) -
            tester.getBottomLeft(find.text('Find my rights')).dy,
        lessThan(60),
      );
    });

    testWidgets('a picked article is brought into view', (tester) async {
      await open(tester);
      for (final (chip, title) in [
        ('Art. 14', _privacy.title),
        ('Art. 28', 'Synthetic article 28'),
      ]) {
        final button = find.widgetWithText(ChoiceChip, chip);
        await tester.scrollUntilVisible(
          button,
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(button);
        await tester.pump();
        await tester.tap(button);
        await settle(tester);
        await tester.pump(const Duration(seconds: 1));
        expect(top(tester, find.text(title)), greaterThan(0), reason: chip);
        expect(
          top(tester, find.text(title)),
          lessThan(tabs(tester)),
          reason: chip,
        );
      }
      expect(questions.questions, isEmpty);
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
      expect(cards(tester), [_privacy.title]);
    });

    testWidgets('that are not there are said', (tester) async {
      repo.items = const [];
      await start(tester);
      expect(find.text('No articles yet'), findsOneWidget);
      expect(find.text('Browse by article'), findsNothing);
    });

    testWidgets('that cannot be loaded offer another try', (tester) async {
      repo.error = StateError('storage');
      await start(tester);
      expect(find.text('Rights could not be loaded'), findsOneWidget);
      repo.error = null;
      await tapText(tester, 'Try again');
      expect(repo.calls, 2);
      expect(cards(tester), [_arrest.title]);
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

  group('the card of an article', () {
    testWidgets('says "Reviewed" only for the text that was reviewed', (
      tester,
    ) async {
      await start(tester);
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
      expect(find.text('Reviewed summary'), findsOneWidget);
      expect(find.text('Not reviewed yet'), findsNothing);
      await tapText(tester, _arrest.title);
      expect(find.text('Draft, not yet legally reviewed'), findsNothing);
    });

    testWidgets('shows the language of the app first', (tester) async {
      await start(tester, urdu: true);
      expect(
        top(tester, find.text(_arrest.simpleUr)),
        lessThan(top(tester, find.text(_arrest.simpleEn))),
      );
      expect(
        tester.widget<Text>(find.text(_arrest.simpleUr)).textDirection,
        TextDirection.rtl,
      );
      expect(
        tester.widget<Text>(find.text(_arrest.simpleEn)).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('cuts a long summary at a sentence and opens the rest', (
      tester,
    ) async {
      const first = 'The first sentence says the most important thing.';
      final long = '$first ${'A further sentence with details. ' * 12}'.trim();
      repo.items = [
        RightsArticle(
          no: '24',
          title: 'Synthetic long article',
          category: 'property',
          keywords: const [],
          simpleEn: long,
          simpleUr: 'مختصر۔',
        ),
      ];
      await start(tester);
      expect(find.text(long), findsNothing);
      final shown = tester
          .widgetList<RichText>(find.byType(RichText))
          .map((text) => text.text.toPlainText())
          .firstWhere((text) => text.startsWith(first));
      expect(shown.length, lessThan(320));
      expect(shown, endsWith('details. … Read more'));

      await tester.tapOnText(find.textRange.ofSubstring('Read more'));
      await tester.pumpAndSettle();
      expect(find.text(long), findsOneWidget);
    });

    testWidgets('opens the whole article with a tap', (tester) async {
      await start(tester);
      await tapText(tester, _arrest.title);
      await tester.pump(const Duration(seconds: 1));

      // The summary is on the card and again in the open sheet.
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

    testWidgets('leads a citizen to the lawyers, and the article is '
        'remembered for the request', (tester) async {
      await start(tester);
      await tapText(tester, _arrest.title);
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
      await tapText(tester, _arrest.title);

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
      expect(
        find.text('Emergency: police stopped or arrested someone'),
        findsOneWidget,
      );
    });

    testWidgets('says it in Urdu', (tester) async {
      repo.items = const [];
      await start(tester, drafts: false, urdu: true);

      expect(find.text('ابھی کوئی جائزہ شدہ آرٹیکل نہیں'), findsOneWidget);
    });
  });

  group('Listen', () {
    Future<void> openArticle(WidgetTester tester, {bool urdu = false}) =>
        start(tester, urdu: urdu);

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
      await tap(tester, 'Art. 14');
      expect(reader.stops, 1);
      expect(find.text('Listen'), findsOneWidget);

      await tap(tester, 'Listen');
      expect(reader.read_.last.text, _privacy.simpleEn);
      await tap(tester, 'Emergency: police stopped or arrested someone');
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
