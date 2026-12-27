import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/admin_review.dart';

final adminReviewRepositoryProvider = Provider<AdminReviewRepository>(
  (ref) => SupabaseAdminReviewRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseAdminReviewRepository implements AdminReviewRepository {
  const SupabaseAdminReviewRepository(this.client);
  final SupabaseClient client;
  Session _session(String userId) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != userId) {
      throw StateError('Session unavailable');
    }
    return session;
  }

  Future<T> _request<T>(
    String userId,
    PostgrestTransformBuilder<T> query,
  ) async {
    final session = _session(userId);
    final result = await query
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    _session(userId);
    return result;
  }

  @override
  Future<int> rejectedCount(String userId) async {
    final rows = await _request(
      userId,
      client.rpc<dynamic>(
        'admin_get_lawyer_applications',
        params: {'p_status': 'rejected'},
        get: true,
      ),
    );
    if (rows is! List ||
        rows.any(
          (row) => row is! Map<String, dynamic> || row['status'] != 'rejected',
        )) {
      throw const FormatException('Invalid review list');
    }
    return rows.length;
  }

  @override
  Future<List<PendingApplication>> pending(String userId) async {
    final rows = await _request(
      userId,
      client.rpc<dynamic>(
        'admin_get_lawyer_applications',
        params: {'p_status': 'pending'},
        get: true,
      ),
    );
    if (rows is! List) throw const FormatException('Invalid review list');
    return List.unmodifiable(
      rows.map((row) {
        if (row is! Map<String, dynamic> ||
            row['lawyer_user_id'] is! String ||
            row['submitted_license'] is! String ||
            row['bar_council'] is! String ||
            row['submitted_at'] is! String ||
            row['status'] != 'pending' ||
            row['display_name'] is! String? ||
            row['city'] is! String?) {
          throw const FormatException('Invalid review item');
        }
        final date = DateTime.tryParse(row['submitted_at'] as String);
        if (date == null ||
            (row['lawyer_user_id'] as String).isEmpty ||
            (row['submitted_license'] as String).trim().isEmpty) {
          throw const FormatException('Invalid review item');
        }
        return PendingApplication(
          id: row['lawyer_user_id'] as String,
          name: row['display_name'] as String?,
          city: row['city'] as String?,
          license: row['submitted_license'] as String,
          council: row['bar_council'] as String,
          submittedAt: date,
        );
      }),
    );
  }

  @override
  Future<void> decide(
    String userId,
    PendingApplication application, {
    required bool approve,
    String? reason,
  }) async {
    final result = await _request(
      userId,
      client.rpc<dynamic>(
        'review_lawyer_application',
        params: {
          'p_lawyer_user_id': application.id,
          'p_decision': approve ? 'approve' : 'reject',
          'p_rejection_reason': approve ? null : reason,
          'p_verified_license': approve ? application.license : null,
        },
      ),
    );
    if (result != null) throw const FormatException('Invalid review response');
  }
}
