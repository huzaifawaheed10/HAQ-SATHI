import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/safety.dart';

final safetyRepositoryProvider = Provider<SafetyRepository>(
  (ref) => SupabaseSafetyRepository(ref.watch(supabaseClientProvider)),
);

/// Blocking, and a lawyer's report about a citizen. Every method throws
/// [SafetyFailure].
abstract interface class SafetyRepository {
  Future<void> block(String owner, SafetyTarget target);
  Future<void> unblock(String owner, String userId);
  Future<List<BlockedPerson>> blocked(String owner);

  /// [target] is a request or a case of the lawyer.
  Future<void> reportCitizen(
    String owner,
    SafetyTarget target,
    String reason,
    String? details,
  );
}

final class SupabaseSafetyRepository implements SafetyRepository {
  const SupabaseSafetyRepository(this.client);
  final SupabaseClient client;

  Map<String, Object?> _named(SafetyTarget target) => switch (target) {
    RequestTarget(:final id) => {'p_request_id': id},
    CaseTarget(:final id) => {'p_case_id': id},
    LawyerTarget(:final id) => {'p_lawyer_id': id},
  };

  Future<Object?> _call(
    String owner,
    String function,
    Map<String, Object?> params,
  ) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw const SafetyFailure(SafetyProblem.refused);
    }
    final Object? answer;
    try {
      answer = await client
          .rpc<dynamic>(function, params: params)
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: requestLimit);
    } on PostgrestException catch (error) {
      throw SafetyFailure(switch (error.code) {
        'PT409' => SafetyProblem.alreadyReported,
        '42501' => SafetyProblem.nobodyThere,
        _ when serverRefused(error) => SafetyProblem.refused,
        _ => SafetyProblem.unconfirmed,
      });
    } on Exception {
      throw const SafetyFailure(SafetyProblem.unconfirmed);
    }
    if (client.auth.currentSession?.user.id != owner) {
      throw const SafetyFailure(SafetyProblem.unconfirmed);
    }
    return answer;
  }

  @override
  Future<void> block(String owner, SafetyTarget target) =>
      _call(owner, 'block_person', _named(target));

  @override
  Future<void> unblock(String owner, String userId) =>
      _call(owner, 'unblock_person', {'p_user_id': userId});

  @override
  Future<List<BlockedPerson>> blocked(String owner) async {
    final rows = await _call(owner, 'get_my_blocks', const {});
    if (rows is! List) throw const SafetyFailure(SafetyProblem.unconfirmed);
    return [
      for (final row in rows)
        if (row case {'user_id': final String id})
          BlockedPerson(userId: id, name: row['display_name'] as String?)
        else
          throw const SafetyFailure(SafetyProblem.unconfirmed),
    ];
  }

  @override
  Future<void> reportCitizen(
    String owner,
    SafetyTarget target,
    String reason,
    String? details,
  ) => _call(owner, 'report_citizen', {
    'p_reason': reason,
    'p_details': details,
    ..._named(target),
  });
}
