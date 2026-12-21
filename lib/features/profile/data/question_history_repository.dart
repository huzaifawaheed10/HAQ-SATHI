import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

abstract interface class QuestionHistoryRepository {
  Future<int> deleteForCitizen(String userId);
}

final questionHistoryRepositoryProvider = Provider<QuestionHistoryRepository>(
  (ref) => SupabaseQuestionHistoryRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseQuestionHistoryRepository
    implements QuestionHistoryRepository {
  const SupabaseQuestionHistoryRepository(this.client);
  final SupabaseClient client;

  @override
  Future<int> deleteForCitizen(String userId) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != userId) {
      throw StateError('Session unavailable');
    }
    final rows = await client
        .from('question_history')
        .delete()
        .eq('citizen_id', userId)
        .select('id')
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    final current = client.auth.currentSession;
    if (current == null || current.isExpired || current.user.id != userId) {
      throw StateError('Session changed');
    }
    return rows.length;
  }
}
