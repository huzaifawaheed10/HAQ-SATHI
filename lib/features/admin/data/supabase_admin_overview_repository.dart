import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/admin_overview.dart';

final adminOverviewRepositoryProvider = Provider<AdminOverviewRepository>(
  (ref) => SupabaseAdminOverviewRepository(ref.watch(supabaseClientProvider)),
);

/// The figures from admin_get_overview_counts and admin_get_article_openings.
/// A server without such a function has no figures of it.
final class SupabaseAdminOverviewRepository implements AdminOverviewRepository {
  const SupabaseAdminOverviewRepository(this.client);
  final SupabaseClient client;

  /// PostgREST's answer for a function it does not know.
  static const _unknownFunction = 'PGRST202';

  @override
  Future<AdminOverviewCounts?> counts(String adminId) =>
      _read(adminId, 'admin_get_overview_counts', parseOverviewCounts);

  @override
  Future<List<ArticleOpenings>?> articleOpenings(String adminId) =>
      _read(adminId, 'admin_get_article_openings', parseArticleOpenings);

  Future<T?> _read<T extends Object>(
    String adminId,
    String function,
    T Function(Object? rows) parse,
  ) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != adminId) {
      throw StateError('Session unavailable');
    }
    final Object? rows;
    try {
      rows = await client
          .rpc<dynamic>(function, params: const {}, get: true)
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    } on PostgrestException catch (error) {
      if (error.code == _unknownFunction) return null;
      rethrow;
    }
    if (client.auth.currentSession?.user.id != adminId) {
      throw StateError('Session changed');
    }
    return parse(rows);
  }
}
