import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/admin_activity.dart';

final adminActivityRepositoryProvider = Provider<AdminActivityRepository>(
  (ref) => SupabaseAdminActivityRepository(ref.watch(supabaseClientProvider)),
);

/// Reads the newest audit rows through admin_get_audit_events (read-only).
final class SupabaseAdminActivityRepository implements AdminActivityRepository {
  const SupabaseAdminActivityRepository(this.client);
  final SupabaseClient client;

  static const _limit = 10;

  @override
  Future<List<AuditEvent>> recent(String adminId) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != adminId) {
      throw StateError('Session unavailable');
    }
    final rows = await client
        .rpc<dynamic>(
          'admin_get_audit_events',
          params: {'p_limit': _limit},
          get: true,
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != adminId) {
      throw StateError('Session changed');
    }
    return parseAuditEvents(rows);
  }
}
