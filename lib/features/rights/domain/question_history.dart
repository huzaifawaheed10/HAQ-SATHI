final class SavedQuestion {
  const SavedQuestion({
    required this.id,
    required this.question,
    required this.articleNumbers,
    required this.askedAt,
  });

  final String id;
  final String question;
  final List<String> articleNumbers;
  final DateTime askedAt;
}

abstract interface class QuestionHistoryRepository {
  Future<List<SavedQuestion>> list();
  Future<void> save(String userId, String question, List<String> articles);
  Future<void> delete(String id);
  Future<void> deleteAll(String userId);
}
