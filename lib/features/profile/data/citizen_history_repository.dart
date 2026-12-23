import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final citizenHistoryRepositoryProvider = Provider<CitizenHistoryRepository>(
  (ref) => CitizenHistoryRepository(ref.watch(supabaseClientProvider)),
);

/// A question the citizen saved from Ask Rights.
class SavedQuestion {
  const SavedQuestion(
    this.question, {
    this.askedAt,
    this.articleNos = const [],
  });
  final String question;
  final DateTime? askedAt;

  /// Constitution article numbers matched when the question was saved.
  final List<String> articleNos;
}

/// A consultation request the citizen sent to a lawyer.
class SentRequest {
  const SentRequest(
    this.description,
    this.status, {
    required this.id,
    this.purpose,
    this.sentAt,
  });
  final String id;
  final String description;

  /// sent, accepted, declined or cancelled.
  final String status;

  /// emergency, legal_issue or consultation.
  final String? purpose;
  final DateTime? sentAt;
}

/// An update the lawyer chose to show the client.
class CaseUpdate {
  const CaseUpdate(this.body, {this.postedAt});
  final String body;
  final DateTime? postedAt;
}

/// A case a lawyer shared with the citizen.
class SharedCase {
  const SharedCase({
    required this.title,
    required this.court,
    required this.stage,
    required this.progressPercent,
    this.hearingAt,
    this.updates = const [],
    this.withdrawn = false,
  });
  final String title;
  final String court;

  /// filed, hearing, evidence, arguments, judgment or closed.
  final String stage;
  final int progressPercent;
  final DateTime? hearingAt;

  /// Newest first.
  final List<CaseUpdate> updates;
  final bool withdrawn;
}

class CitizenHistory {
  const CitizenHistory(this.questions, this.requests, this.cases);
  final List<SavedQuestion> questions;
  final List<SentRequest> requests;
  final List<SharedCase> cases;
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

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
          .select('question,matched_article_nos,created_at')
          .eq('citizen_id', owner)
          .order('created_at', ascending: false),
    );
    final requests = await read(
      client
          .from('consultation_requests')
          .select('id,description,status,purpose,created_at')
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
    final sharedCases = <SharedCase>[];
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
        SharedCase(
          title: r['title'] as String,
          court: r['court'] as String,
          stage: r['stage'] as String,
          progressPercent: (r['progress_percent'] as num?)?.toInt() ?? 0,
          hearingAt: _time(r['hearing_at']),
          updates: updates
              .map(
                (u) => CaseUpdate(
                  u['body'] as String,
                  postedAt: _time(u['posted_at']),
                ),
              )
              .toList(growable: false),
          withdrawn: r['withdrawn_at'] != null,
        ),
      );
    }
    return CitizenHistory(
      questions
          .map(
            (r) => SavedQuestion(
              r['question'] as String,
              askedAt: _time(r['created_at']),
              articleNos: [
                for (final number
                    in (r['matched_article_nos'] as List?) ?? const [])
                  '$number',
              ],
            ),
          )
          .toList(growable: false),
      requests
          .map(
            (r) => SentRequest(
              r['description'] as String,
              r['status'] as String,
              id: r['id'] as String,
              purpose: r['purpose'] as String?,
              sentAt: _time(r['created_at']),
            ),
          )
          .toList(growable: false),
      sharedCases,
    );
  }
}
