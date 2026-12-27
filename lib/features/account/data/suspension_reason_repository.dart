import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final suspensionReasonRepositoryProvider = Provider<SuspensionReasonRepository>(
  (ref) =>
      SupabaseSuspensionReasonRepository(ref.watch(supabaseClientProvider)),
);

/// Why the signed-in lawyer is suspended.
abstract interface class SuspensionReasonRepository {
  /// Null when the server gives none.
  Future<String?> reason(String owner);
}

final class SupabaseSuspensionReasonRepository
    implements SuspensionReasonRepository {
  const SupabaseSuspensionReasonRepository(this.client);
  final SupabaseClient client;

  @override
  Future<String?> reason(String owner) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    final rows = await client
        .rpc<List<Map<String, dynamic>>>(
          'get_my_lawyer_application',
          params: const {},
          get: true,
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != owner) {
      throw StateError('Session changed');
    }
    final reason = rows.firstOrNull?['suspension_reason'];
    return reason is String && reason.trim().isNotEmpty ? reason.trim() : null;
  }
}
