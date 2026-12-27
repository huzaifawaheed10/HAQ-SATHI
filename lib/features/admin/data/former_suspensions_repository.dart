import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final formerSuspensionsRepositoryProvider =
    Provider<FormerSuspensionsRepository>(
      (ref) => SupabaseFormerSuspensionsRepository(
        ref.watch(supabaseClientProvider),
      ),
    );

/// A suspension of a deleted account with the licence number of an applicant.
final class FormerSuspension {
  const FormerSuspension({
    required this.council,
    required this.reason,
    required this.suspendedAt,
  });
  final String council;
  final String reason;
  final DateTime suspendedAt;
}

abstract interface class FormerSuspensionsRepository {
  /// By the id of the waiting applicant.
  Future<Map<String, FormerSuspension>> load(String owner);
}

final class SupabaseFormerSuspensionsRepository
    implements FormerSuspensionsRepository {
  const SupabaseFormerSuspensionsRepository(this.client);
  final SupabaseClient client;

  @override
  Future<Map<String, FormerSuspension>> load(String owner) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    final rows = await client
        .rpc<List<Map<String, dynamic>>>('admin_get_former_suspensions')
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != owner) {
      throw StateError('Session changed');
    }
    // The newest comes first, and is kept.
    final found = <String, FormerSuspension>{};
    for (final row in rows) {
      found.putIfAbsent(
        row['lawyer_user_id'] as String,
        () => FormerSuspension(
          council: row['bar_council'] as String,
          reason: row['reason'] as String,
          suspendedAt: DateTime.parse(row['suspended_at'] as String),
        ),
      );
    }
    return found;
  }
}
