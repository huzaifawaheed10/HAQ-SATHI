import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/data/article_review_repository.dart';
import 'package:haqsathi/features/rights/domain/article_review.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/presentation/article_reviews_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/memory_preferences.dart';

RightsArticle _article({
  String title = 'Synthetic title',
  String en = 'Synthetic summary.',
  String ur = 'مصنوعی خلاصہ۔',
  String? reviewedBy,
}) => RightsArticle(
  no: '10',
  title: title,
  category: 'police',
  keywords: const ['arrest'],
  simpleEn: en,
  simpleUr: ur,
  reviewedBy: reviewedBy,
);

class _Reviews implements ArticleReviewRepository {
  List<ArticleReview>? copy;
  Completer<List<ArticleReview>> answer = Completer();

  @override
  Future<List<ArticleReview>?> onPhone() async => copy;

  @override
  Future<List<ArticleReview>> load() => answer.future;
}

void main() {
  final review = ArticleReview(
    articleNo: '10',
    reviewer: 'Synthetic Reviewer',
    reviewedOn: DateTime(2027, 1, 5),
    textHash: articleTextHash(_article()),
  );

  test('the mark of a text is its SHA-256', () {
    expect(articleTextHash(_article()), matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(articleTextHash(_article()), articleTextHash(_article()));
  });

  test('a review counts only for the text that was reviewed', () {
    expect(isReviewed(_article(), {'10': review}), isTrue);
    expect(isReviewed(_article(), const {}), isFalse);
    for (final changed in [
      _article(title: 'Another title'),
      _article(en: 'Another summary.'),
      _article(ur: 'دوسرا خلاصہ۔'),
    ]) {
      expect(isReviewed(changed, {'10': review}), isFalse);
    }
    // An article that came with the app as reviewed.
    expect(isReviewed(_article(reviewedBy: 'Synthetic'), const {}), isTrue);
  });

  test('the server gives the reviews, and the phone keeps them', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final asked = <String>[];
    server.listen((request) async {
      asked.add(request.uri.path);
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode([
          {
            'article_no': '10',
            'reviewer_name': 'Synthetic Reviewer',
            'reviewed_on': '2027-01-05',
            'text_hash': review.textHash,
          },
        ]),
      );
      await request.response.close();
    });
    final client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    final repository = SupabaseArticleReviewRepository(
      () => client,
      MemoryPreferences(),
    );

    expect(await repository.onPhone(), isNull);
    final [loaded] = await repository.load();
    expect(
      (loaded.articleNo, loaded.reviewer, loaded.reviewedOn, loaded.textHash),
      ('10', 'Synthetic Reviewer', DateTime(2027, 1, 5), review.textHash),
    );
    expect(asked, ['/rest/v1/article_reviews']);
    expect((await repository.onPhone())!.single.reviewer, loaded.reviewer);
  });

  test('without internet the reviews on the phone count', () async {
    final repository = _Reviews()..copy = [review];
    final container = ProviderContainer(
      overrides: [
        articleReviewRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container.listen(articleReviewsProvider, (_, _) {});
    expect(container.read(articleReviewsProvider), isEmpty);
    await pumpEventQueue();
    expect(container.read(articleReviewsProvider).keys, ['10']);

    repository.answer.completeError(const SocketException('offline'));
    await pumpEventQueue();
    expect(container.read(articleReviewsProvider).keys, ['10']);
  });

  test('a review that was taken back is gone', () async {
    final repository = _Reviews()..copy = [review];
    final container = ProviderContainer(
      overrides: [
        articleReviewRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container.listen(articleReviewsProvider, (_, _) {});
    repository.answer.complete(const []);
    await pumpEventQueue();
    expect(container.read(articleReviewsProvider), isEmpty);
  });
}
