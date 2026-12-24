import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

abstract interface class ArticleOpeningRepository {
  /// Adds one to today's count of this article. The server keeps the number
  /// only: not who opened it, and not what they had asked.
  Future<void> count(String articleNo);
}

final articleOpeningRepositoryProvider = Provider<ArticleOpeningRepository>(
  (ref) => SupabaseArticleOpeningRepository(ref.watch(supabaseClientProvider)),
);

/// Calls count_article_opening. The article number goes in the body of the
/// request, because servers log the address of each one.
final class SupabaseArticleOpeningRepository
    implements ArticleOpeningRepository {
  const SupabaseArticleOpeningRepository(this.client);
  final SupabaseClient client;

  @override
  Future<void> count(String articleNo) => client
      .rpc<void>('count_article_opening', params: {'p_article_no': articleNo})
      .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
}
