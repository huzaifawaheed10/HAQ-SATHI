import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/report_moderation.dart';

final reportModerationRepositoryProvider = Provider<ReportModerationRepository>(
  (ref) =>
      SupabaseReportModerationRepository(ref.watch(supabaseClientProvider)),
);

/// Reports read with the admin's own access: the table's read rule lets an
/// active admin with current consent see every report. Only
/// admin_resolve_report can close one. Report text and reasons are never
/// logged, and never put in a URL, which servers do log.
final class SupabaseReportModerationRepository
    implements ReportModerationRepository {
  const SupabaseReportModerationRepository(this.client);
  final SupabaseClient client;

  static const _timeout = Duration(seconds: 15);

  /// Raised when the report is not open, or its lawyer cannot be suspended.
  static const _wrongState = '55000';

  /// The signed-in session of [adminId], or null when there is none.
  Session? _session(String adminId) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != adminId) {
      return null;
    }
    return session;
  }

  Future<T> _read<T>(String adminId, PostgrestTransformBuilder<T> query) async {
    final session = _session(adminId);
    if (session == null) throw StateError('Session unavailable');
    final result = await query
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: _timeout);
    if (client.auth.currentSession?.user.id != adminId) {
      throw StateError('Session changed');
    }
    return result;
  }

  @override
  Future<List<ModerationReport>> reports(String adminId) async {
    // Open reports come first, so a row limit on the server never hides one.
    final rows = await _read(
      adminId,
      client
          .from('reports')
          .select('id,lawyer_id,reason,details,status,created_at')
          .order('status', ascending: true)
          .order('created_at'),
    );
    if (rows.isEmpty) return const [];
    final (lawyers, flagged) = await (
      _lawyers(adminId, {for (final row in rows) _text(row['lawyer_id'])}),
      _flagged(adminId),
    ).wait;
    // One unreadable row fails the whole list, so no report goes missing
    // without a word.
    return List.unmodifiable([
      for (final row in rows)
        _report(row, lawyers[row['lawyer_id']], flagged[row['lawyer_id']] ?? 0),
    ]);
  }

  /// The reported lawyers' names, and whether they are suspended. A suspended
  /// lawyer's public profile is hidden from admins too, so the names come
  /// from the admin review function.
  Future<Map<String, ({String? name, bool suspended})>> _lawyers(
    String adminId,
    Set<String> ids,
  ) async {
    final rows = await _read(
      adminId,
      client
          .rpc<dynamic>(
            'admin_get_lawyer_applications',
            params: {'p_status': 'all'},
            get: true,
          )
          .inFilter('lawyer_user_id', ids.toList())
          .select('lawyer_user_id,display_name,status'),
    );
    return {
      for (final row in rows)
        _text(row['lawyer_user_id']): (
          name: _optionalText(row['display_name']),
          suspended: row['status'] == 'suspended',
        ),
    };
  }

  /// The lawyers that three or more people reported, and by how many.
  Future<Map<String, int>> _flagged(String adminId) async {
    final rows = await _read(
      adminId,
      client.rpc<dynamic>(
        'admin_get_flagged_lawyers',
        params: const {},
        get: true,
      ),
    );
    return {
      for (final row in rows as List)
        _text((row as Map)['lawyer_id']): row['reporters'] as int,
    };
  }

  static ModerationReport _report(
    Map<String, dynamic> row,
    ({String? name, bool suspended})? lawyer,
    int reporters,
  ) => ModerationReport(
    id: _text(row['id']),
    lawyerName: lawyer?.name,
    lawyerSuspended: lawyer?.suspended ?? false,
    reporters: reporters,
    reason: _text(row['reason']),
    details: _optionalText(row['details']),
    status: switch (row['status']) {
      'open' => ReportStatus.open,
      'dismissed' => ReportStatus.dismissed,
      'action_taken' => ReportStatus.actionTaken,
      _ => throw const FormatException('Invalid report'),
    },
    reportedAt: DateTime.parse(_text(row['created_at'])),
  );

  static String _text(Object? value) =>
      value is String ? value : throw const FormatException('Invalid report');

  /// Null for a missing or blank value.
  static String? _optionalText(Object? value) =>
      value == null || _text(value).trim().isEmpty ? null : _text(value);

  @override
  Future<void> resolve(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  }) async {
    final session = _session(adminId);
    // Not sent, so nothing can have changed.
    if (session == null) {
      throw const ReportActionFailure(ReportActionProblem.notDone);
    }
    final Object? answer;
    try {
      answer = await client
          .rpc<dynamic>(
            'admin_resolve_report',
            params: {
              'p_report_id': report.id,
              'p_decision': decision.name,
              'p_resolution_reason': reason.trim(),
            },
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: _timeout);
    } on PostgrestException catch (error) {
      if (!serverRefused(error)) {
        throw const ReportActionFailure(ReportActionProblem.unconfirmed);
      }
      final resolved =
          error.code == _wrongState && await _isResolved(adminId, report.id);
      throw ReportActionFailure(
        resolved
            ? ReportActionProblem.alreadyResolved
            : ReportActionProblem.notDone,
      );
    } catch (_) {
      throw const ReportActionFailure(ReportActionProblem.unconfirmed);
    }
    // The function answers with nothing, once it has committed.
    if (answer != null || client.auth.currentSession?.user.id != adminId) {
      throw const ReportActionFailure(ReportActionProblem.unconfirmed);
    }
  }

  /// Whether a refused report is closed or gone. The server uses one code for
  /// that and for a lawyer it cannot suspend, so the report is read again.
  Future<bool> _isResolved(String adminId, String reportId) async {
    try {
      final row = await _state(adminId, reportId);
      return row?['status'] != 'open';
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> _state(String adminId, String reportId) =>
      _read(
        adminId,
        client
            .from('reports')
            .select('status,reviewed_by,resolution_reason')
            .eq('id', reportId)
            .maybeSingle(),
      );

  @override
  Future<ReportCheck> check(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  }) async {
    final Map<String, dynamic>? row;
    try {
      row = await _state(adminId, report.id);
    } catch (_) {
      throw const ReportActionFailure(ReportActionProblem.unconfirmed);
    }
    if (row == null) return ReportCheck.resolvedOtherwise;
    if (row['status'] == 'open') return ReportCheck.stillOpen;
    final recorded = switch (decision) {
      ReportDecision.dismiss => 'dismissed',
      ReportDecision.suspend => 'action_taken',
    };
    return row['status'] == recorded &&
            row['reviewed_by'] == adminId &&
            row['resolution_reason'] == reason.trim()
        ? ReportCheck.done
        : ReportCheck.resolvedOtherwise;
  }
}
