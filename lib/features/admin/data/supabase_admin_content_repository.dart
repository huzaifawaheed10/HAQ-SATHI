import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../emergency/domain/helpline.dart';
import '../../rights/domain/article_review.dart';
import '../domain/admin_content.dart';

final adminContentRepositoryProvider = Provider<AdminContentRepository>(
  (ref) => SupabaseAdminContentRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseAdminContentRepository implements AdminContentRepository {
  const SupabaseAdminContentRepository(this.client);
  final SupabaseClient client;

  Future<void> _call(
    String adminId,
    String function,
    Map<String, Object?> params,
  ) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != adminId) {
      throw const ContentFailure(ContentProblem.notDone);
    }
    try {
      await client
          .rpc<dynamic>(function, params: params)
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: requestLimit);
    } on PostgrestException catch (error) {
      throw ContentFailure(
        error.code == '22023' ? ContentProblem.invalid : ContentProblem.notDone,
      );
    } catch (_) {
      throw const ContentFailure(ContentProblem.notDone);
    }
  }

  @override
  Future<void> saveHelpline(
    String adminId,
    Helpline helpline, {
    required bool isNew,
  }) => _call(adminId, 'admin_save_helpline', {
    'p_id': isNew ? null : helpline.id,
    'p_name_en': helpline.nameEn,
    'p_name_ur': helpline.nameUr,
    'p_phone': helpline.phone,
    'p_jurisdiction': helpline.area,
    'p_source_url': helpline.source,
    'p_note_en': helpline.noteEn,
    'p_note_ur': helpline.noteUr,
  });

  @override
  Future<void> removeHelpline(String adminId, String id) =>
      _call(adminId, 'admin_remove_helpline', {'p_id': id});

  @override
  Future<void> saveReview(String adminId, ArticleReview review) =>
      _call(adminId, 'admin_save_article_review', {
        'p_article_no': review.articleNo,
        'p_reviewer_name': review.reviewer,
        'p_reviewed_on': review.reviewedOn.toIso8601String().substring(0, 10),
        'p_text_hash': review.textHash,
      });

  @override
  Future<void> removeReview(String adminId, String articleNo) => _call(
    adminId,
    'admin_remove_article_review',
    {'p_article_no': articleNo},
  );
}
