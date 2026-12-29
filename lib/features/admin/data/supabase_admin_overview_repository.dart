import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/admin_overview.dart';

final adminOverviewRepositoryProvider = Provider<AdminOverviewRepository>(
  (ref) => SupabaseAdminOverviewRepository(ref.watch(supabaseClientProvider)),
);

/// The figures from admin_get_overview_counts and admin_get_searched_articles.
final class SupabaseAdminOverviewRepository implements AdminOverviewRepository {
  const SupabaseAdminOverviewRepository(this.client);
  final SupabaseClient client;

  @override
  Future<AdminOverviewCounts> counts(String adminId) =>
      _read(adminId, 'admin_get_overview_counts', parseOverviewCounts);

  @override
  Future<List<ArticleSearches>> searchedArticles(String adminId) =>
      _read(adminId, 'admin_get_searched_articles', parseSearchedArticles);

  Future<T> _read<T>(
    String adminId,
    String function,
    T Function(Object? rows) parse,
  ) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != adminId) {
      throw StateError('Session unavailable');
    }
    final rows = await client
        .rpc<dynamic>(function, params: const {}, get: true)
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != adminId) {
      throw StateError('Session changed');
    }
    return parse(rows);
  }
}
