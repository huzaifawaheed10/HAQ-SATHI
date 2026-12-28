import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/storage/phone_copy.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/article_review.dart';

final articleReviewRepositoryProvider = Provider<ArticleReviewRepository>(
  (ref) =>
      SupabaseArticleReviewRepository(() => ref.read(supabaseClientProvider)),
);

/// Everybody may read the reviews, also without an account.
final class SupabaseArticleReviewRepository implements ArticleReviewRepository {
  SupabaseArticleReviewRepository(
    this._client, [
    SharedPreferencesAsync? preferences,
  ]) : _copy = PhoneCopy('haqsathi.article_reviews.v1', preferences);
  final SupabaseClient Function() _client;
  final PhoneCopy _copy;

  static ArticleReview _review(Map<String, dynamic> row) => ArticleReview(
    articleNo: row['article_no'] as String,
    reviewer: row['reviewer_name'] as String,
    reviewedOn: DateTime.parse(row['reviewed_on'] as String),
    textHash: row['text_hash'] as String,
  );

  @override
  Future<List<ArticleReview>?> onPhone() => _copy.read(_review);

  @override
  Future<List<ArticleReview>> load() async {
    final rows = await _client()
        .from('article_reviews')
        .select('article_no,reviewer_name,reviewed_on,text_hash')
        .order('article_no', ascending: true)
        .retry(enabled: false, requestTimeout: requestLimit);
    final reviews = rows.map(_review).toList(growable: false);
    await _copy.write(rows);
    return reviews;
  }
}
