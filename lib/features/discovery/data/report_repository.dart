import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';

/// The server refused the report, so nothing was sent.
final class ReportRefused implements Exception {
  const ReportRefused({required this.notAllowed, this.code});
  final String? code;

  /// Whether this citizen may not send it at all.
  final bool notAllowed;
}

abstract interface class ReportRepository {
  /// How many reports [owner] has sent about [lawyer]. Read before a report
  /// is sent, and again when it is not clear whether it arrived.
  Future<int> count(String owner, String lawyer);

  /// Whether the admin still has a report of [owner] about [lawyer] open.
  Future<bool> hasOpen(String owner, String lawyer);

  /// Throws [ReportRefused] when nothing was sent. After any other error the
  /// report may have arrived.
  Future<void> submit(
    String owner,
    String lawyer,
    String reason,
    String? details,
  );
}

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => SupabaseReportRepository(ref.watch(supabaseClientProvider)),
);

/// Records only the attempt state and scoped identifiers, never report text.
/// If storage is unavailable, the caller must not start an insert.
final reportAttemptStoreProvider = Provider<ReportAttemptStore>(
  (ref) => ReportAttemptStore(),
);

class ReportAttemptStore {
  String _key(String owner, String lawyer) => 'report.attempt.$owner.$lawyer';
  Future<String?> read(String owner, String lawyer) =>
      SharedPreferencesAsync().getString(_key(owner, lawyer));
  Future<void> write(String owner, String lawyer, String state) =>
      SharedPreferencesAsync().setString(_key(owner, lawyer), state);
  Future<void> remove(String owner, String lawyer) =>
      SharedPreferencesAsync().remove(_key(owner, lawyer));
}

final class SupabaseReportRepository implements ReportRepository {
  SupabaseReportRepository(this.client);
  final SupabaseClient client;

  Session _session(String owner) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    return session;
  }

  @override
  Future<int> count(String owner, String lawyer) async {
    final session = _session(owner);
    final rows = await client
        .from('reports')
        .select('id')
        .eq('reporter_id', owner)
        .eq('lawyer_id', lawyer)
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    _session(owner);
    return rows.length;
  }

  @override
  Future<bool> hasOpen(String owner, String lawyer) async {
    final session = _session(owner);
    final rows = await client
        .from('reports')
        .select('id')
        .eq('reporter_id', owner)
        .eq('lawyer_id', lawyer)
        .eq('status', 'open')
        .limit(1)
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    _session(owner);
    return rows.isNotEmpty;
  }

  @override
  Future<void> submit(
    String owner,
    String lawyer,
    String reason,
    String? details,
  ) async {
    final session = _session(owner);
    final List<Map<String, dynamic>> result;
    try {
      result = await client
          .from('reports')
          .insert({
            'reporter_id': owner,
            'lawyer_id': lawyer,
            'reason': reason,
            'details': details,
          })
          .select('id')
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    } on PostgrestException catch (error) {
      if (!serverRefused(error)) rethrow;
      throw ReportRefused(notAllowed: error.code == '42501', code: error.code);
    }
    if (client.auth.currentSession?.user.id != owner || result.length != 1) {
      throw StateError('Report outcome unconfirmed');
    }
  }
}
