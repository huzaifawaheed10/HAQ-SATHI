import 'dart:typed_data';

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

  Future<List<Object?>> _applications(String userId, String status) async {
    final rows = await _request(
      userId,
      client.rpc<dynamic>(
        'admin_get_lawyer_applications',
        params: {'p_status': status},
        get: true,
      ),
    );
    return rows is List
        ? rows
        : throw const FormatException('Invalid review list');
  }

  @override
  Future<List<PastDecision>> decisions(String userId, {int most = 5}) async {
    final decided = <PastDecision>[];
    for (final row in await _applications(userId, 'all')) {
      switch (row) {
        case {'status': 'pending'}:
          break;
        case {
          'status': final String status,
          'display_name': final String? name,
          'rejection_reason': final String? reason,
          'reviewed_at': final String at,
        }:
          final approved = status != 'rejected';
          decided.add((
            name: name,
            approved: approved,
            reason: approved ? null : reason,
            at: DateTime.parse(at),
          ));
        default:
          throw const FormatException('Invalid review item');
      }
    }
    decided.sort((a, b) => b.at.compareTo(a.at));
    return decided.take(most).toList(growable: false);
  }

  @override
  Future<Uint8List> barCard(String userId, String path) async {
    _session(userId);
    final photo = await client.storage
        .from('bar-cards')
        .download(path)
        .timeout(const Duration(seconds: 45));
    _session(userId);
    return photo;
  }

  @override
  Future<List<PendingApplication>> pending(String userId) async {
    final rows = await _applications(userId, 'pending');
    return List.unmodifiable(
      rows.map((row) {
        if (row is! Map<String, dynamic> ||
            row['lawyer_user_id'] is! String ||
            row['submitted_license'] is! String ||
            row['bar_council'] is! String ||
            row['submitted_at'] is! String ||
            row['status'] != 'pending' ||
            row['display_name'] is! String? ||
            row['city'] is! String? ||
            row['education'] is! String? ||
            row['bar_card_path'] is! String?) {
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
          education: row['education'] as String?,
          areasEn: List<String>.from(row['areas_en'] as List),
          areasUr: List<String>.from(row['areas_ur'] as List),
          barCardPath: row['bar_card_path'] as String?,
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
