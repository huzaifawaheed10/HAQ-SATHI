import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/rights/data/article_opening_repository.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/data/phone_read_aloud.dart';
import 'package:haqsathi/features/rights/domain/read_aloud.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';
import 'package:haqsathi/features/rights/presentation/request_article.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/content_files.dart';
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
  keywords: ['privacy'],
  simpleEn: 'Your home and dignity are protected.',
  simpleUr: 'آپ کا گھر اور وقار محفوظ ہے۔',
);

class FakeRights implements RightsContentRepository {
  Completer<List<RightsArticle>>? pending;
  Object? error;
  List<RightsArticle> items = const [_arrest, _privacy];
  int calls = 0;

  @override
  Future<List<RightsArticle>> articles() async {
    calls++;
    if (error case final failure?) throw failure;
    return pending == null ? items : pending!.future;
  }
}

class FakeOpenings implements ArticleOpeningRepository {
  final counted = <String>[];
  Object? error;

  @override
  Future<void> count(String articleNo) async {
    counted.add(articleNo);
    if (error case final failure?) throw failure;
  }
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
  late FakeOpenings openings;
  late FakeCitizenSession auth;
  late FakeRights repo;

  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeRights();
    openings = FakeOpenings();
    reader = FakeReader();
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    bool urdu = false,
    bool drafts = true,
  }) => pumpFeature(
    tester,
    screen: const AskRightsScreen(),
    locale: Locale(urdu ? 'ur' : 'en'),
    overrides: [
      ...signedInOverrides(auth),
      rightsContentRepositoryProvider.overrideWithValue(repo),
      articleOpeningRepositoryProvider.overrideWithValue(openings),
      onlineStatusProvider.overrideWith((ref) => Stream.value(true)),
      readAloudProvider.overrideWithValue(reader),
      rightsAreDraftsProvider.overrideWithValue(drafts),
    ],
  );

  testWidgets('loading says articles are loading and shows the draft banner', (
    tester,
  ) async {
    repo.pending = Completer<List<RightsArticle>>();
    await start(tester);

    expect(find.text('Loading articles…'), findsOneWidget);
    expect(find.text('This usually takes a few seconds.'), findsOneWidget);
    // The S23 sentence does not fit while the rights themselves load.
    expect(
      find.textContaining('read your rights while you wait'),
      findsNothing,
    );
    expect(find.text('Draft, not yet legally reviewed'), findsOneWidget);
  });

  testWidgets('empty content shows the empty state', (tester) async {
    repo.items = const [];
    await start(tester);

    expect(find.text('No articles yet'), findsOneWidget);
    expect(find.text('Draft, not yet legally reviewed'), findsOneWidget);
  });

  testWidgets('error offers retry that reloads the content', (tester) async {
    repo.error = StateError('storage');
    await start(tester);

    expect(find.text('Rights could not be loaded'), findsOneWidget);
    repo.error = null;
    await tapText(tester, 'Try again');

    expect(repo.calls, 2);
    expect(find.text(_arrest.title), findsOneWidget);
  });

  testWidgets('success lists articles and search filters them', (tester) async {
    await start(tester);

    expect(find.text(_arrest.title), findsOneWidget);
    expect(find.text(_privacy.title), findsOneWidget);
    expect(find.text('Draft, not yet legally reviewed'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'dignity');
    await settle(tester);
    expect(find.text(_privacy.title), findsOneWidget);
    expect(find.text(_arrest.title), findsNothing);
  });

  group('on a small phone, with all the article buttons,', () {
    Future<void> open(WidgetTester tester) async {
      repo.items = [
        // First, so that all the other buttons lie between its button and it.
        _privacy,
        for (var no = 1; no <= 23; no++)
          RightsArticle(
            no: 'X$no',
            title: 'Article X$no',
            category: 'police',
            keywords: const [],
            simpleEn: 'Summary.',
            simpleUr: 'خلاصہ۔',
          ),
        _arrest,
      ];
      await start(tester);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await settle(tester);
    }

    // Where the bottom tabs begin.
    double tabs(WidgetTester tester) =>
        tester.getTopLeft(find.byType(NavigationBar)).dy;

    testWidgets('the search box is on the first screen', (tester) async {
      await open(tester);

      expect(
        tester.getBottomLeft(find.byType(TextField)).dy,
        lessThan(tabs(tester)),
      );
    });

    testWidgets('what is searched for comes right after the box', (
      tester,
    ) async {
      await open(tester);
      await tester.scrollUntilVisible(
        find.byType(TextField),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byType(TextField), 'privacy');
      await settle(tester);

      expect(find.byType(ChoiceChip), findsNothing);
      expect(
        tester.getTopLeft(find.text(_privacy.title)).dy -
            tester.getBottomLeft(find.byType(TextField)).dy,
        lessThan(120),
      );
    });

    testWidgets('a picked article is brought into view', (tester) async {
      await open(tester);
      final button = find.widgetWithText(ChoiceChip, 'Art. 14');
      await tester.scrollUntilVisible(
        button,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(button);
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));

      final title = tester.getTopLeft(find.text(_privacy.title)).dy;
      expect(title, greaterThan(0));
      expect(title, lessThan(tabs(tester)));
    });
  });

  testWidgets('opening an article counts its number, and nothing else', (
    tester,
  ) async {
    await start(tester);
    await tester.enterText(find.byType(TextField), 'arrest');
    await settle(tester);
    expect(openings.counted, isEmpty);

    openings.error = StateError('no connection');
    await tapText(tester, _arrest.title);
    expect(openings.counted, ['10']);
    // It opens without the count, too.
    expect(find.text('Keywords'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('from an article, a citizen goes to the lawyers and the article '
      'is remembered for the request', (tester) async {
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

  testWidgets('a lawyer reading an article is not offered that', (
    tester,
  ) async {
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

  testWidgets('a search with no match shows the no-match state', (
    tester,
  ) async {
    await start(tester);

    await tester.enterText(find.byType(TextField), 'zzzz-no-such-word');
    await settle(tester);

    expect(find.text('No article matches'), findsOneWidget);
  });

  testWidgets('the exact text opens on the card, with its source and page', (
    tester,
  ) async {
    await start(tester);
    // The article without a text has no such part.
    expect(find.text('Exact text'), findsOneWidget);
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
    // Reading it is not opening the article.
    expect(openings.counted, isEmpty);
  });

  testWidgets('each card says what its summary is', (tester) async {
    await start(tester);
    expect(find.text('Based on Article 10 · Stored summary'), findsOneWidget);
  });

  testWidgets('tapping an article opens its summary sheet', (tester) async {
    await start(tester);

    await tapText(tester, _arrest.title);

    // The summary is shown in the list tile and again in the open sheet.
    expect(find.text(_arrest.simpleEn), findsNWidgets(2));
    expect(find.text('Keywords'), findsOneWidget);
  });

  test('the draft file parses into articles in debug builds', () async {
    // flutter test runs with kDebugMode true, so the real asset is loaded.
    final articles = await BundledRightsContentRepository(
      bundle: ContentFiles(),
    ).articles();

    expect(articles, isNotEmpty);
    expect(articles.map((a) => a.no), contains('10'));
    expect(articles.every((a) => a.simpleUr.isNotEmpty), isTrue);
  });

  group('a release build', () {
    testWidgets('says clearly that no article is reviewed yet', (tester) async {
      repo.items = const [];
      await start(tester, drafts: false);

      expect(find.text('No reviewed articles yet'), findsOneWidget);
      expect(find.textContaining('waiting for legal review'), findsOneWidget);
      expect(find.text('Draft, not yet legally reviewed'), findsNothing);
      expect(find.textContaining('summaries are drafts'), findsNothing);
      // What does not depend on the articles stays.
      expect(find.text('Open the emergency guide →'), findsOneWidget);
    });

    testWidgets('says it in Urdu', (tester) async {
      repo.items = const [];
      await start(tester, drafts: false, urdu: true);

      expect(find.text('ابھی کوئی جائزہ شدہ آرٹیکل نہیں'), findsOneWidget);
    });

    testWidgets('shows a reviewed article without the draft mark', (
      tester,
    ) async {
      await start(tester, drafts: false);
      await tester.tap(find.text(_arrest.title));
      await tester.pumpAndSettle();

      expect(find.text('Draft, not yet legally reviewed'), findsNothing);
      // The line under the list; the notice on top speaks of the app.
      expect(
        find.text(
          'Summaries are general information, not legal advice.',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
    });
  });

  group('Listen', () {
    Future<void> openArticle(WidgetTester tester, {bool urdu = false}) async {
      await start(tester, urdu: urdu);
      await tester.tap(find.text(_arrest.title));
      await tester.pumpAndSettle();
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

    testWidgets('stops when the article is closed', (tester) async {
      await openArticle(tester);
      await tap(tester, 'Listen');
      await tap(tester, 'Close');
      expect(reader.stops, 1);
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
