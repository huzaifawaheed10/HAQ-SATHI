import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/case_progress.dart';

final caseProgressRepositoryProvider = Provider<CaseProgressRepository>(
  (ref) => SupabaseCaseProgressRepository(ref.watch(supabaseClientProvider)),
);

/// Stage moves through advance_case_stage and updates through
/// post_case_update. The text of an update is never logged, and never put in
/// a URL, which servers do log.
final class SupabaseCaseProgressRepository implements CaseProgressRepository {
  const SupabaseCaseProgressRepository(this.client);
  final SupabaseClient client;

  static const _timeout = Duration(seconds: 15);

  /// Enough of the newest updates to find the one just sent.
  static const _recentUpdates = 20;

  /// The signed-in session of [lawyerId], or null when there is none.
  Session? _session(String lawyerId) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != lawyerId) {
      return null;
    }
    return session;
  }

  /// A read whose failure becomes [problem], so callers never see the
  /// server's own message.
  Future<T> _read<T>(
    String lawyerId,
    PostgrestTransformBuilder<T> query, {
    required CaseActionProblem problem,
  }) async {
    final session = _session(lawyerId);
    if (session == null) throw CaseActionFailure(problem);
    try {
      final result = await query
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: _timeout);
      if (client.auth.currentSession?.user.id == lawyerId) return result;
    } catch (_) {
      // Reported below, without the cause.
    }
    throw CaseActionFailure(problem);
  }

  /// Calls [function] once. A refusal is [CaseActionProblem.outdated] when
  /// [isOutdated] holds for the stage the case has now, and otherwise not
  /// done. Without a clear answer the action is unconfirmed.
  Future<Object?> _call(
    String lawyerId,
    String caseId,
    String function,
    Map<String, Object?> params, {
    required bool Function(CaseStage stage) isOutdated,
  }) async {
    final session = _session(lawyerId);
    // Not sent, so nothing can have changed.
    if (session == null) {
      throw const CaseActionFailure(CaseActionProblem.notDone);
    }
    final Object? answer;
    try {
      answer = await client
          .rpc<dynamic>(function, params: params)
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: _timeout);
    } on PostgrestException catch (error) {
      if (!serverRefused(error)) {
        throw const CaseActionFailure(CaseActionProblem.unconfirmed);
      }
      CaseStage? stage;
      try {
        stage = await stageOf(lawyerId, caseId);
      } on CaseActionFailure {
        // The refusal stands; only its reason stays unknown.
      }
      throw CaseActionFailure(
        stage != null && isOutdated(stage)
            ? CaseActionProblem.outdated
            : CaseActionProblem.notDone,
      );
    } catch (_) {
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
    if (client.auth.currentSession?.user.id != lawyerId) {
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
    return answer;
  }

  @override
  Future<void> moveToNextStage(
    String lawyerId,
    String caseId,
    CaseStage from,
  ) async {
    final next = from.next;
    if (next == null) throw const CaseActionFailure(CaseActionProblem.notDone);
    final stage = await _call(lawyerId, caseId, 'advance_case_stage', {
      'p_case_id': caseId,
      'p_next_stage': next.name,
    }, isOutdated: (stage) => stage != from);
    // The function answers with the stage it has set.
    if (stage != next.name) {
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
  }

  @override
  Future<CaseStage> stageOf(String lawyerId, String caseId) async {
    final rows = await _read(
      lawyerId,
      client
          .rpc<dynamic>('get_my_cases', params: const {}, get: true)
          .eq('case_id', caseId)
          .select('stage'),
      problem: CaseActionProblem.unconfirmed,
    );
    final stage = rows.isEmpty ? null : CaseStage.parse(rows.first['stage']);
    return stage ??
        (throw const CaseActionFailure(CaseActionProblem.unconfirmed));
  }

  Future<List<Map<String, dynamic>>> _updates(
    String lawyerId,
    String caseId,
    String columns, {
    int limit = _recentUpdates,
    required CaseActionProblem problem,
  }) => _read(
    lawyerId,
    client
        .from('case_updates')
        .select(columns)
        .eq('case_id', caseId)
        .order('posted_at')
        .limit(limit),
    problem: problem,
  );

  @override
  Future<CaseUpdate> prepareUpdate(
    String lawyerId,
    String caseId,
    String body,
  ) async {
    final rows = await _updates(
      lawyerId,
      caseId,
      'id',
      problem: CaseActionProblem.notDone,
    );
    return CaseUpdate(
      caseId: caseId,
      body: body.trim(),
      earlier: {for (final row in rows) '${row['id']}'},
    );
  }

  @override
  Future<void> postUpdate(String lawyerId, CaseUpdate update) async {
    final id = await _call(lawyerId, update.caseId, 'post_case_update', {
      'p_case_id': update.caseId,
      'p_body': update.body,
      'p_visible_to_client': false,
    }, isOutdated: (stage) => stage == CaseStage.closed);
    // The function answers with the new update's id.
    if (id is! String || id.isEmpty) {
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
  }

  @override
  Future<bool> isPosted(String lawyerId, CaseUpdate update) async {
    final rows = await _updates(
      lawyerId,
      update.caseId,
      'id,body',
      problem: CaseActionProblem.unconfirmed,
    );
    return rows.any(
      (row) =>
          row['body'] == update.body && !update.earlier.contains(row['id']),
    );
  }

  @override
  Future<List<SavedCaseUpdate>> savedUpdates(
    String lawyerId,
    String caseId,
  ) async {
    final rows = await _updates(
      lawyerId,
      caseId,
      'body,posted_at',
      limit: listedCaseUpdates,
      problem: CaseActionProblem.unconfirmed,
    );
    // A lawyer who has lost access gets no updates and no error either.
    // Reading the case tells that apart from a case without updates.
    if (rows.isEmpty) await stageOf(lawyerId, caseId);
    try {
      return [
        for (final row in rows)
          SavedCaseUpdate(
            body: row['body'] as String,
            postedAt: DateTime.parse(row['posted_at'] as String),
          ),
      ];
    } catch (_) {
      // Without the cause, which could hold the text of an update.
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
  }
}
