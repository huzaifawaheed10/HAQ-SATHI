import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/suspended_lawyer.dart';

final suspendedLawyersRepositoryProvider = Provider<SuspendedLawyersRepository>(
  (ref) =>
      SupabaseSuspendedLawyersRepository(ref.watch(supabaseClientProvider)),
);

/// Reads with admin_get_lawyer_applications and lifts a suspension with
/// admin_reinstate_lawyer. Reasons are never logged.
final class SupabaseSuspendedLawyersRepository
    implements SuspendedLawyersRepository {
  const SupabaseSuspendedLawyersRepository(this.client);
  final SupabaseClient client;

  static const _timeout = Duration(seconds: 15);

  Session? _session(String adminId) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != adminId) {
      return null;
    }
    return session;
  }

  @override
  Future<List<SuspendedLawyer>> suspended(String adminId) async {
    final session = _session(adminId);
    if (session == null) throw StateError('Session unavailable');
    final rows = await client
        .rpc<dynamic>(
          'admin_get_lawyer_applications',
          params: {'p_status': 'suspended'},
          get: true,
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: _timeout);
    if (client.auth.currentSession?.user.id != adminId) {
      throw StateError('Session changed');
    }
    if (rows is! List) throw const FormatException('Invalid lawyer list');
    return [
      for (final row in rows)
        switch (row) {
          {
            'lawyer_user_id': final String id,
            'display_name': final String? name,
            'verified_license': final String license,
            'suspension_reason': final String reason,
          } =>
            SuspendedLawyer(
              id: id,
              name: name,
              license: license,
              reason: reason,
            ),
          // Without the row, which holds a name and a reason.
          _ => throw const FormatException('Invalid suspended lawyer'),
        },
    ];
  }

  @override
  Future<void> reinstate(
    String adminId,
    String lawyerId, {
    required String reason,
    required bool listed,
  }) async {
    final session = _session(adminId);
    if (session == null) throw const ReinstateFailure(ReinstateProblem.notDone);
    final Object? answer;
    try {
      answer = await client
          .rpc<dynamic>(
            'admin_reinstate_lawyer',
            params: {
              'p_lawyer_user_id': lawyerId,
              'p_reason': reason.trim(),
              'p_list_after_reinstatement': listed,
            },
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: _timeout);
    } on PostgrestException catch (error) {
      throw ReinstateFailure(
        !serverRefused(error)
            ? ReinstateProblem.unconfirmed
            // The code alone is also that of someone who is not an admin.
            : listed && error.message.contains('before relisting')
            ? ReinstateProblem.cannotBeListed
            : ReinstateProblem.notDone,
      );
    } catch (_) {
      throw const ReinstateFailure(ReinstateProblem.unconfirmed);
    }
    // The function answers with nothing, once it has committed.
    if (answer != null || client.auth.currentSession?.user.id != adminId) {
      throw const ReinstateFailure(ReinstateProblem.unconfirmed);
    }
  }
}
