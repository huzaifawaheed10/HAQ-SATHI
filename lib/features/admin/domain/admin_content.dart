import '../../emergency/domain/helpline.dart';
import '../../rights/domain/article_review.dart';

/// Why a change did not go through.
enum ContentProblem {
  /// The server found something wrong in it, such as a wrong address.
  invalid,

  /// It was not sent, or no answer came back.
  notDone,
}

final class ContentFailure implements Exception {
  const ContentFailure(this.problem);
  final ContentProblem problem;

  @override
  String toString() => 'ContentFailure(${problem.name})';
}

/// The helplines and the reviews of the articles, which only an administrator
/// changes. The server writes each change to its log. Everything throws a
/// [ContentFailure].
abstract interface class AdminContentRepository {
  /// Changes the helpline with the same id, or adds it when [isNew].
  Future<void> saveHelpline(
    String adminId,
    Helpline helpline, {
    required bool isNew,
  });
  Future<void> removeHelpline(String adminId, String id);
  Future<void> saveReview(String adminId, ArticleReview review);
  Future<void> removeReview(String adminId, String articleNo);
}
