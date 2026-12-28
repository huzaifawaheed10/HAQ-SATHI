import 'package:haqsathi/features/rights/domain/asked_question.dart';

/// Keeps questions in memory. While [offline], what is asked waits.
final class FakeQuestions implements QuestionRepository {
  final questions = <AskedQuestion>[];
  bool offline = false;
  int sends = 0;

  /// Who asked last.
  String? owner;

  /// Whose questions an earlier start of the app left on the phone.
  String? onPhone;

  @override
  Future<void> save(
    String owner,
    String text,
    List<String> articles, {
    required DateTime askedAt,
  }) async {
    this.owner = owner;
    questions.insert(
      0,
      AskedQuestion(
        id: 'q${questions.length + 1}',
        text: text,
        articles: articles,
        askedAt: askedAt,
        waits: offline,
      ),
    );
  }

  @override
  Future<List<AskedQuestion>> load(String owner) async => [...questions];

  @override
  Future<void> sendWaiting(String owner) async {
    sends++;
    if (offline) return;
    for (final (index, question) in questions.indexed) {
      questions[index] = question.sent();
    }
  }

  @override
  Future<void> deleteAll(String owner) async {
    if (offline) throw StateError('No connection');
    questions.clear();
  }

  @override
  Future<String?> ownerOnPhone() async => onPhone;

  @override
  Future<void> forgetOnPhone() async {
    onPhone = null;
    questions.clear();
  }
}
