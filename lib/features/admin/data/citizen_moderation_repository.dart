import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/supabase_client_provider.dart';

final citizenModerationRepositoryProvider =
    Provider<CitizenModerationRepository>(
      (ref) => SupabaseCitizenModerationRepository(
        ref.watch(supabaseClientProvider),
      ),
    );

final class CitizenReport {
  const CitizenReport({
    required this.id,
    this.citizenName,
    this.lawyerName,
    required this.reason,
    this.details,
    required this.open,
    required this.createdAt,
  });
  final String id;
  final String? citizenName;
  final String? lawyerName;
  final String reason;
  final String? details;
  final bool open;
  final DateTime createdAt;
}

final class SuspendedCitizen {
  const SuspendedCitizen({
    required this.userId,
    this.name,
    required this.reason,
  });
  final String userId;
  final String? name;
  final String reason;
}

/// The action was refused or got no clear answer.
final class CitizenModerationFailure implements Exception {
  const CitizenModerationFailure();
}

/// Reports lawyers made about citizens, and what an administrator does.
abstract interface class CitizenModerationRepository {
  Future<List<CitizenReport>> reports(String admin);
  Future<List<SuspendedCitizen>> suspended(String admin);
  Future<void> resolve(
    String admin,
    String reportId, {
    required bool suspend,
    required String reason,
  });
  Future<void> reinstate(String admin, String userId, String reason);
}

final class SupabaseCitizenModerationRepository
    implements CitizenModerationRepository {
  const SupabaseCitizenModerationRepository(this.client);
  final SupabaseClient client;

  Future<Object?> _call(
    String admin,
    String function, [
    Map<String, Object?> params = const {},
  ]) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != admin) {
      throw const CitizenModerationFailure();
    }
    final Object? answer;
    try {
      answer = await client
          .rpc<dynamic>(function, params: params)
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: requestLimit);
    } on Exception {
      throw const CitizenModerationFailure();
    }
    if (client.auth.currentSession?.user.id != admin) {
      throw const CitizenModerationFailure();
    }
    return answer;
  }

  @override
  Future<List<CitizenReport>> reports(String admin) async {
    final rows = await _call(admin, 'admin_get_citizen_reports');
    return [
      for (final row in rows as List)
        CitizenReport(
          id: (row as Map)['id'] as String,
          citizenName: row['citizen_name'] as String?,
          lawyerName: row['lawyer_name'] as String?,
          reason: row['reason'] as String,
          details: row['details'] as String?,
          open: row['status'] == 'open',
          createdAt: DateTime.parse(row['created_at'] as String),
        ),
    ];
  }

  @override
  Future<List<SuspendedCitizen>> suspended(String admin) async {
    final rows = await _call(admin, 'admin_get_suspended_citizens');
    return [
      for (final row in rows as List)
        SuspendedCitizen(
          userId: (row as Map)['user_id'] as String,
          name: row['display_name'] as String?,
          reason: row['reason'] as String,
        ),
    ];
  }

  @override
  Future<void> resolve(
    String admin,
    String reportId, {
    required bool suspend,
    required String reason,
  }) => _call(admin, 'admin_resolve_citizen_report', {
    'p_report_id': reportId,
    'p_decision': suspend ? 'suspend' : 'dismiss',
    'p_reason': reason,
  });

  @override
  Future<void> reinstate(String admin, String userId, String reason) => _call(
    admin,
    'admin_reinstate_citizen',
    {'p_citizen_id': userId, 'p_reason': reason},
  );
}
