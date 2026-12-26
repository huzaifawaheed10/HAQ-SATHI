import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/features/rights/data/article_opening_repository.dart';
import 'package:haqsathi/features/rights/data/draft_rights_content_repository.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';
import 'package:material_ui/material_ui.dart';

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

void main() {
  late FakeOpenings openings;
  late FakeCitizenSession auth;
  late FakeRights repo;

  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeRights();
    openings = FakeOpenings();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester) => pumpFeature(
    tester,
    screen: const AskRightsScreen(),
    overrides: [
      ...signedInOverrides(auth),
      rightsContentRepositoryProvider.overrideWithValue(repo),
      articleOpeningRepositoryProvider.overrideWithValue(openings),
      onlineStatusProvider.overrideWith((ref) => Stream.value(true)),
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

  test(
    'the bundled draft asset parses into articles in debug builds',
    () async {
      // flutter test runs with kDebugMode true, so the real asset is loaded.
      final articles = await const DraftRightsContentRepository().articles();

      expect(articles, isNotEmpty);
      expect(articles.map((a) => a.no), contains('10'));
      expect(articles.every((a) => a.simpleUr.isNotEmpty), isTrue);
    },
  );
}
