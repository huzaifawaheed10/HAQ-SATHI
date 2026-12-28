/// A question that a citizen asked in Ask Rights.
final class AskedQuestion {
  const AskedQuestion({
    required this.id,
    required this.text,
    required this.articles,
    required this.askedAt,
    this.waits = false,
  });

  final String id;
  final String text;

  /// The numbers of the articles that matched, the best one first.
  final List<String> articles;
  final DateTime askedAt;

  /// Whether it is only on this phone, until there is internet.
  final bool waits;

  AskedQuestion sent() =>
      AskedQuestion(id: id, text: text, articles: articles, askedAt: askedAt);

  @override
  bool operator ==(Object other) =>
      other is AskedQuestion &&
      other.id == id &&
      other.text == text &&
      other.articles.join(',') == articles.join(',') &&
      other.askedAt == askedAt &&
      other.waits == waits;

  @override
  int get hashCode => Object.hash(id, text, articles.join(','), askedAt, waits);

  @override
  String toString() => '$id "$text" $articles $askedAt${waits ? ' waits' : ''}';
}

/// The most questions that are kept on the phone and shown.
const keptQuestions = 50;

/// The history of questions of one citizen. A question is on the phone at
/// once, and on the server as soon as there is internet.
abstract interface class QuestionRepository {
  Future<void> save(
    String owner,
    String text,
    List<String> articles, {
    required DateTime askedAt,
  });

  /// The newest [keptQuestions]. Without internet the ones on the phone.
  Future<List<AskedQuestion>> load(String owner);

  /// Sends what was asked without internet.
  Future<void> sendWaiting(String owner);

  /// Deletes all questions of [owner], on the server and on the phone.
  Future<void> deleteAll(String owner);

  /// Whose questions are on this phone, or null.
  Future<String?> ownerOnPhone();

  /// Takes the questions off this phone. The ones on the server stay.
  Future<void> forgetOnPhone();
}
