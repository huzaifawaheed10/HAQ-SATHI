import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/supabase/supabase_client_provider.dart';

abstract interface class ReportRepository {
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
}

final class SupabaseReportRepository implements ReportRepository {
  SupabaseReportRepository(this.client);
  final SupabaseClient client;

  @override
  Future<void> submit(
    String owner,
    String lawyer,
    String reason,
    String? details,
  ) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    final result = await client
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
    if (client.auth.currentSession?.user.id != owner || result.length != 1) {
      throw StateError('Report outcome unconfirmed');
    }
  }
}
