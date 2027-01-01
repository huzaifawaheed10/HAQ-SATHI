import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/question_history.dart';

final class SupabaseQuestionHistoryRepository
    implements QuestionHistoryRepository {
  const SupabaseQuestionHistoryRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<SavedQuestion>> list() => guardRemote(() async {
    final rows = await _client
        .from('question_history')
        .select()
        .order('created_at', ascending: false)
        .limit(100);
    return [
      for (final row in rows)
        SavedQuestion(
          id: row['id'] as String,
          question: row['question'] as String,
          articleNumbers: (row['matched_article_nos'] as List<dynamic>)
              .cast<String>(),
          askedAt: DateTime.parse(row['created_at'] as String),
        ),
    ];
  });

  @override
  Future<void> save(String userId, String question, List<String> articles) =>
      guardRemote(
        () => _client.from('question_history').insert({
          'citizen_id': userId,
          'question': question,
          'matched_article_nos': articles,
        }),
      );

  @override
  Future<void> delete(String id) =>
      guardRemote(() => _client.from('question_history').delete().eq('id', id));

  @override
  Future<void> deleteAll(String userId) => guardRemote(
    () => _client.from('question_history').delete().eq('citizen_id', userId),
  );
}
