import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'rights_article.dart';

/// Who reviewed the summaries of an article, and when.
final class ArticleReview {
  const ArticleReview({
    required this.articleNo,
    required this.reviewer,
    required this.reviewedOn,
    required this.textHash,
  });
  final String articleNo;
  final String reviewer;
  final DateTime reviewedOn;

  /// [articleTextHash] of the text that was reviewed.
  final String textHash;
}

/// A mark that changes with every change of the title or a summary.
String articleTextHash(RightsArticle article) => sha256
    .convert(
      utf8.encode(
        [
          article.no,
          article.title,
          article.simpleEn,
          article.simpleUr,
        ].join('\n'),
      ),
    )
    .toString();

/// Whether the text of [article] that this app shows was reviewed. A review of
/// an older text does not count.
bool isReviewed(RightsArticle article, Map<String, ArticleReview> reviews) =>
    article.reviewedBy != null ||
    reviews[article.no]?.textHash == articleTextHash(article);

abstract interface class ArticleReviewRepository {
  /// The last list this phone got, or null.
  Future<List<ArticleReview>?> onPhone();

  /// The list on the server. It is kept on the phone.
  Future<List<ArticleReview>> load();
}
