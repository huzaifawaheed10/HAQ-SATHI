import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/verified_lawyer.dart';

final verifiedLawyersRepositoryProvider = Provider<VerifiedLawyersRepository>(
  (ref) => SupabaseVerifiedLawyersRepository(ref.watch(supabaseClientProvider)),
);

/// Reads with admin_get_lawyer_applications and suspends with
/// admin_suspend_lawyer. Reasons are never logged.
final class SupabaseVerifiedLawyersRepository
    implements VerifiedLawyersRepository {
  const SupabaseVerifiedLawyersRepository(this.client);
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
  Future<List<VerifiedLawyer>> verified(String adminId) async {
    final session = _session(adminId);
    if (session == null) throw StateError('Session unavailable');
    final rows = await client
        .rpc<dynamic>(
          'admin_get_lawyer_applications',
          params: {'p_status': 'verified'},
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
            'city': final String? city,
            'verified_license': final String license,
          } =>
            VerifiedLawyer(id: id, name: name, city: city, license: license),
          // Without the row, which holds a name.
          _ => throw const FormatException('Invalid verified lawyer'),
        },
    ];
  }

  @override
  Future<void> suspend(
    String adminId,
    String lawyerId, {
    required String reason,
  }) async {
    final session = _session(adminId);
    if (session == null) throw const SuspendFailure(SuspendProblem.notDone);
    final Object? answer;
    try {
      answer = await client
          .rpc<dynamic>(
            'admin_suspend_lawyer',
            params: {'p_lawyer_user_id': lawyerId, 'p_reason': reason.trim()},
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: _timeout);
    } on PostgrestException catch (error) {
      throw SuspendFailure(
        serverRefused(error)
            ? SuspendProblem.notDone
            : SuspendProblem.unconfirmed,
      );
    } catch (_) {
      throw const SuspendFailure(SuspendProblem.unconfirmed);
    }
    // The function answers with nothing, once it has committed.
    if (answer != null || client.auth.currentSession?.user.id != adminId) {
      throw const SuspendFailure(SuspendProblem.unconfirmed);
    }
  }
}
