import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/article_review_repository.dart';
import '../domain/article_review.dart';

/// The recorded reviews by the number of their article: first the ones this
/// phone knows, then the ones on the server.
final articleReviewsProvider =
    NotifierProvider.autoDispose<
      ArticleReviewsController,
      Map<String, ArticleReview>
    >(ArticleReviewsController.new);

final class ArticleReviewsController
    extends Notifier<Map<String, ArticleReview>> {
  @override
  Map<String, ArticleReview> build() {
    unawaited(_load());
    return const {};
  }

  Future<void> _load() async {
    void show(List<ArticleReview>? reviews) {
      if (!ref.mounted || reviews == null) return;
      state = {for (final review in reviews) review.articleNo: review};
    }

    try {
      final repository = ref.read(articleReviewRepositoryProvider);
      show(await repository.onPhone());
      show(await repository.load());
    } catch (_) {
      // An article without a known review is shown as not reviewed.
    }
  }
}
