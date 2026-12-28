import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/case_fee.dart';
import '../domain/case_progress.dart';

final caseProgressRepositoryProvider = Provider<CaseProgressRepository>(
  (ref) => SupabaseCaseProgressRepository(ref.watch(supabaseClientProvider)),
);

/// Stage moves through advance_case_stage, updates through post_case_update
/// and payments through mark_case_paid. The text of an update is never logged, and never put in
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
  /// [isOutdated], which reads the case again, says so, and otherwise not
  /// done. Without a clear answer the action is unconfirmed.
  Future<Object?> _call(
    String lawyerId,
    String function,
    Map<String, Object?> params, {
    required Future<bool> Function() isOutdated,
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
      if (error.code == 'PT403') {
        throw const CaseActionFailure(CaseActionProblem.blocked);
      }
      var outdated = false;
      try {
        outdated = await isOutdated();
      } on CaseActionFailure {
        // The refusal stands; only its reason stays unknown.
      }
      throw CaseActionFailure(
        outdated ? CaseActionProblem.outdated : CaseActionProblem.notDone,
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
    final stage = await _call(lawyerId, 'advance_case_stage', {
      'p_case_id': caseId,
      'p_next_stage': next.name,
    }, isOutdated: () async => await stageOf(lawyerId, caseId) != from);
    // The function answers with the stage it has set.
    if (stage != next.name) {
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
  }

  /// What the server holds in [column] of the case, or null when the case is
  /// not there.
  Future<Object?> _valueOf(
    String lawyerId,
    String caseId,
    String column,
  ) async {
    final rows = await _read(
      lawyerId,
      client
          .rpc<dynamic>('get_my_cases', params: const {}, get: true)
          .eq('case_id', caseId)
          .select(column),
      problem: CaseActionProblem.unconfirmed,
    );
    return rows.isEmpty ? null : rows.first[column];
  }

  @override
  Future<CaseStage> stageOf(String lawyerId, String caseId) async =>
      CaseStage.parse(await _valueOf(lawyerId, caseId, 'stage')) ??
      (throw const CaseActionFailure(CaseActionProblem.unconfirmed));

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
    String body, {
    bool visible = false,
  }) async {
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
      visible: visible,
    );
  }

  @override
  Future<void> postUpdate(String lawyerId, CaseUpdate update) async {
    final caseId = update.caseId;
    final id = await _call(
      lawyerId,
      'post_case_update',
      {
        'p_case_id': caseId,
        'p_body': update.body,
        'p_visible_to_client': update.visible,
      },
      isOutdated: () async =>
          await stageOf(lawyerId, caseId) == CaseStage.closed,
    );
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
      'body,posted_at,visible_to_client',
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
            visible: row['visible_to_client'] as bool,
          ),
      ];
    } catch (_) {
      // Without the cause, which could hold the text of an update.
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
  }

  @override
  Future<void> markPaid(String lawyerId, String caseId) async {
    final paidAt = await _call(lawyerId, 'mark_case_paid', {
      'p_case_id': caseId,
    }, isOutdated: () => isPaid(lawyerId, caseId));
    // The function answers with the time it has recorded.
    if (paidAt is! String || DateTime.tryParse(paidAt) == null) {
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
  }

  @override
  Future<bool> isPaid(String lawyerId, String caseId) async {
    final status =
        FeeStatus.parse(await _valueOf(lawyerId, caseId, 'payment_status')) ??
        (throw const CaseActionFailure(CaseActionProblem.unconfirmed));
    return status == FeeStatus.paid;
  }

  @override
  Future<void> stopSharing(String lawyerId, String caseId) async {
    final at = await _call(lawyerId, 'withdraw_case_sharing', {
      'p_case_id': caseId,
    }, isOutdated: () async => false);
    // The function answers with the time at which sharing stopped.
    if (at is! String || at.isEmpty) {
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
  }

  @override
  Future<bool> isShared(String lawyerId, String caseId) async {
    final rows = await _read(
      lawyerId,
      client
          .from('case_shares')
          .select('withdrawn_at')
          .eq('lawyer_user_id', lawyerId)
          .eq('case_id', caseId),
      problem: CaseActionProblem.unconfirmed,
    );
    if (rows.isEmpty) {
      throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    }
    return rows.first['withdrawn_at'] == null;
  }

  /// update_case replaces every detail of a case, so the others are read
  /// first and sent back as they are.
  @override
  Future<void> setReminder(String lawyerId, String caseId, int? minutes) async {
    final rows = await _read(
      lawyerId,
      client
          .rpc<dynamic>('get_my_cases', params: const {}, get: true)
          .eq('case_id', caseId)
          .select(
            'title,client_name,court,case_type,hearing_at,private_notes,'
            'fee_amount_paisa',
          ),
      problem: CaseActionProblem.notDone,
    );
    if (rows.isEmpty) throw const CaseActionFailure(CaseActionProblem.notDone);
    final saved = rows.first;
    await _call(lawyerId, 'update_case', {
      'p_case_id': caseId,
      'p_title': saved['title'],
      'p_client_name': saved['client_name'],
      'p_court': saved['court'],
      'p_case_type': saved['case_type'],
      'p_hearing_at': saved['hearing_at'],
      'p_reminder_minutes': minutes,
      'p_private_notes': saved['private_notes'],
      'p_fee_amount_paisa': saved['fee_amount_paisa'],
    }, isOutdated: () async => false);
  }
}
