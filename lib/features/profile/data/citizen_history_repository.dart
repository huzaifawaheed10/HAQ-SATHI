import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final citizenHistoryRepositoryProvider = Provider<CitizenHistoryRepository>(
  (ref) => CitizenHistoryRepository(ref.watch(supabaseClientProvider)),
);

class CitizenHistoryItem {
  const CitizenHistoryItem(
    this.title,
    this.status, {
    this.updates = const [],
    this.hearingAt,
    this.withdrawn = false,
  });
  final String title;
  final String status;
  final List<String> updates;
  final String? hearingAt;
  final bool withdrawn;
}

class CitizenHistory {
  const CitizenHistory(this.questions, this.requests, this.cases);
  final List<CitizenHistoryItem> questions;
  final List<CitizenHistoryItem> requests;
  final List<CitizenHistoryItem> cases;
}

class CitizenHistoryRepository {
  CitizenHistoryRepository(this.client);
  final SupabaseClient client;

  Future<CitizenHistory> load(String owner) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    Future<List<Map<String, dynamic>>> read(
      PostgrestTransformBuilder<List<Map<String, dynamic>>> query,
    ) async {
      final result = await query
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
      if (client.auth.currentSession?.user.id != owner) {
        throw StateError('Session changed');
      }
      return result;
    }

    final questions = await read(
      client
          .from('question_history')
          .select('question')
          .eq('citizen_id', owner)
          .order('created_at', ascending: false),
    );
    final requests = await read(
      client
          .from('consultation_requests')
          .select('description,status')
          .eq('citizen_id', owner)
          .order('created_at', ascending: false),
    );
    final cases = await read(
      client
          .from('case_shares')
          .select(
            'case_id,title,court,stage,progress_percent,hearing_at,withdrawn_at',
          )
          .eq('citizen_id', owner)
          .order('shared_at', ascending: false),
    );
    final sharedCases = <CitizenHistoryItem>[];
    for (final r in cases) {
      final updates = await read(
        client
            .from('case_updates')
            .select('body,posted_at')
            .eq('case_id', r['case_id'] as String)
            .eq('visible_to_client', true)
            .order('posted_at', ascending: false),
      );
      sharedCases.add(
        CitizenHistoryItem(
          r['title'] as String,
          '${r['court']} · ${r['stage']} · ${r['progress_percent']}%',
          updates: updates
              .map((u) => '${u['posted_at']}\n${u['body']}')
              .toList(growable: false),
          hearingAt: r['hearing_at'] as String?,
          withdrawn: r['withdrawn_at'] != null,
        ),
      );
    }
    return CitizenHistory(
      questions
          .map((r) => CitizenHistoryItem(r['question'] as String, ''))
          .toList(growable: false),
      requests
          .map(
            (r) => CitizenHistoryItem(
              r['description'] as String,
              r['status'] as String,
            ),
          )
          .toList(growable: false),
      sharedCases,
    );
  }
}
