import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';

final requestFollowUpRepositoryProvider = Provider<RequestFollowUpRepository>(
  (ref) => SupabaseRequestFollowUpRepository(ref.watch(supabaseClientProvider)),
);

enum RatingProblem {
  /// This citizen gave this lawyer stars before. Those stay.
  alreadyRated,

  /// The server did not accept it. Nothing was saved.
  refused,

  /// No answer came back, so it may have been saved.
  unconfirmed,
}

final class RatingFailure implements Exception {
  const RatingFailure(this.problem);
  final RatingProblem problem;
}

/// What a citizen can do with a request after sending it.
abstract interface class RequestFollowUpRepository {
  /// Whether a request to this lawyer still waits for an answer, or was
  /// accepted and has no case yet.
  Future<bool> hasOpenRequest(String owner, String lawyer);

  /// Cancels a request that has no answer. After an error the result is
  /// unknown.
  Future<void> cancel(String owner, String requestId);

  /// Gives the lawyer who accepted this request one to five [stars]. That is
  /// possible once for each lawyer. Throws [RatingFailure].
  Future<void> rate(String owner, String requestId, int stars);
}

final class SupabaseRequestFollowUpRepository
    implements RequestFollowUpRepository {
  const SupabaseRequestFollowUpRepository(this.client);
  final SupabaseClient client;

  /// PostgREST's answer for a function it does not know.
  static const _unknownFunction = 'PGRST202';

  Session _session(String owner) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    return session;
  }

  Future<T> _send<T>(String owner, PostgrestBuilder<T, T, T> query) async {
    final result = await query
        .setHeader('Authorization', 'Bearer ${_session(owner).accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != owner) {
      throw StateError('Session changed');
    }
    return result;
  }

  @override
  Future<bool> hasOpenRequest(String owner, String lawyer) async {
    _session(owner);
    final rows = await _send(
      owner,
      client
          .from('consultation_requests')
          .select('id,status')
          .eq('citizen_id', owner)
          .eq('lawyer_id', lawyer)
          .inFilter('status', ['sent', 'accepted']),
    );
    if (rows.any((row) => row['status'] == 'sent')) return true;
    try {
      for (final row in rows) {
        // True for an accepted request that has no case.
        final noCase = await _send(
          owner,
          client.rpc<bool>(
            'can_end_consultation_request',
            params: {'p_request_id': row['id']},
            get: true,
          ),
        );
        if (noCase) return true;
      }
    } on PostgrestException catch (error) {
      if (error.code != _unknownFunction) rethrow;
    }
    return false;
  }

  @override
  Future<void> cancel(String owner, String requestId) => _send(
    owner,
    client.rpc<dynamic>(
      'cancel_consultation_request',
      params: {'p_request_id': requestId},
    ),
  );

  @override
  Future<void> rate(String owner, String requestId, int stars) async {
    try {
      await _send(
        owner,
        client.rpc<dynamic>(
          'rate_lawyer',
          params: {'p_request_id': requestId, 'p_stars': stars},
        ),
      );
    } on PostgrestException catch (error) {
      throw RatingFailure(
        error.code == 'PT409'
            ? RatingProblem.alreadyRated
            : serverRefused(error)
            ? RatingProblem.refused
            : RatingProblem.unconfirmed,
      );
    } catch (_) {
      throw const RatingFailure(RatingProblem.unconfirmed);
    }
  }
}
