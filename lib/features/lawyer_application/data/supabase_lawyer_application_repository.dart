import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/lawyer_application.dart';

final lawyerApplicationRepositoryProvider =
    Provider<LawyerApplicationRepository>(
      (ref) => SupabaseLawyerApplicationRepository(
        ref.watch(supabaseClientProvider),
      ),
    );

final class SupabaseLawyerApplicationRepository
    implements LawyerApplicationRepository {
  const SupabaseLawyerApplicationRepository(this.client);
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
  Future<LawyerApplication?> load(String userId) async {
    final rows = await _request(
      userId,
      client
          .rpc<dynamic>(
            'get_my_lawyer_application',
            params: const {},
            get: true,
          )
          .limit(2),
    );
    if (rows is! List || rows.length > 1) {
      throw const FormatException('Invalid application result count');
    }
    if (rows.isEmpty) return null;
    final row = rows.single;
    if (row is! Map<String, dynamic>) {
      throw const FormatException('Invalid application row');
    }
    final status = switch (row['status']) {
      'pending' => ApplicationStatus.pending,
      'rejected' => ApplicationStatus.rejected,
      _ => throw const FormatException('Unsupported application status'),
    };
    final license = row['submitted_license'];
    final council = row['bar_council'];
    final reason = row['rejection_reason'];
    // The same RPC already returns the submission and review times; a value
    // that is present but not a timestamp is malformed, like any other field.
    final submitted = row['submitted_at'];
    final submittedAt = submitted is String
        ? DateTime.tryParse(submitted)
        : null;
    final reviewed = row['reviewed_at'];
    final reviewedAt = reviewed is String ? DateTime.tryParse(reviewed) : null;
    if (license is! String ||
        council is! String ||
        reason is! String? ||
        (submitted != null && submittedAt == null) ||
        (reviewed != null && reviewedAt == null) ||
        (status == ApplicationStatus.rejected &&
            (reason == null || reason.trim().isEmpty)) ||
        (status == ApplicationStatus.pending && reason != null)) {
      throw const FormatException('Invalid application response');
    }
    return LawyerApplication(
      status: status,
      license: license,
      barCouncil: council,
      rejectionReason: reason,
      submittedAt: submittedAt,
      reviewedAt: reviewedAt,
    );
  }

  @override
  Future<String?> savedName(String userId) async {
    final rows = await _request(
      userId,
      client
          .from('profiles')
          .select('display_name')
          .eq('user_id', userId)
          .limit(2),
    );
    if (rows case [{'display_name': final String? name}]) return name;
    throw const FormatException('Invalid profile response');
  }

  @override
  Future<void> submit(
    String userId, {
    required String fullName,
    required String license,
    required String barCouncil,
  }) async {
    final result = await _request(
      userId,
      client.rpc<dynamic>(
        'submit_lawyer_application',
        params: {
          'p_full_name': fullName,
          'p_submitted_license': license,
          'p_bar_council': barCouncil,
        },
      ),
    );
    if (result != null) {
      throw const FormatException('Invalid submission response');
    }
  }
}
