import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/admin_overview.dart';

final adminOverviewRepositoryProvider = Provider<AdminOverviewRepository>(
  (ref) => SupabaseAdminOverviewRepository(ref.watch(supabaseClientProvider)),
);

/// The figures from admin_get_overview_counts. Its draft is in
/// supabase/drafts; until it is on the server, there are no figures.
final class SupabaseAdminOverviewRepository implements AdminOverviewRepository {
  const SupabaseAdminOverviewRepository(this.client);
  final SupabaseClient client;

  /// PostgREST's answer for a function it does not know.
  static const _unknownFunction = 'PGRST202';

  @override
  Future<AdminOverviewCounts?> counts(String adminId) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != adminId) {
      throw StateError('Session unavailable');
    }
    final Object? rows;
    try {
      rows = await client
          .rpc<dynamic>(
            'admin_get_overview_counts',
            params: const {},
            get: true,
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    } on PostgrestException catch (error) {
      if (error.code == _unknownFunction) return null;
      rethrow;
    }
    if (client.auth.currentSession?.user.id != adminId) {
      throw StateError('Session changed');
    }
    return parseOverviewCounts(rows);
  }
}
