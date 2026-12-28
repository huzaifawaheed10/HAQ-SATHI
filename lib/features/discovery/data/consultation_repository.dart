import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/ids/new_id.dart';
import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';

final consultationRepositoryProvider = Provider<ConsultationRepository>(
  (ref) => ConsultationRepository(ref.watch(supabaseClientProvider)),
);

/// What the server holds after a request was sent.
enum RequestOutcome {
  /// This request.
  sent,

  /// The request of an earlier try that had no answer, with another text.
  /// This one was not sent.
  earlierArrived,
}

/// Why the server refused a request.
enum RequestRefusal {
  /// A request to this lawyer is still open.
  alreadyOpen,

  /// The citizen has no name saved.
  needsName,

  /// One of the two blocked the other.
  blocked,

  /// The terms of use are not accepted.
  terms,

  /// The daily limit is reached.
  tooMany,
  other,
}

RequestRefusal requestRefusal(String? code) => switch (code) {
  'PT409' => RequestRefusal.alreadyOpen,
  'PT422' => RequestRefusal.needsName,
  'PT403' => RequestRefusal.blocked,
  'PT428' => RequestRefusal.terms,
  'PT429' => RequestRefusal.tooMany,
  _ => RequestRefusal.other,
};

/// The server refused the request, so nothing was sent.
final class RequestRefused implements Exception {
  const RequestRefused([this.reason = RequestRefusal.other]);
  final RequestRefusal reason;
}

/// Keeps the key of a request until the server confirmed it, so that a
/// second try cannot arrive twice. Never keeps its text.
class RequestAttemptStore {
  String _name(String owner, String lawyer) => 'request.attempt.$owner.$lawyer';
  Future<String?> read(String owner, String lawyer) =>
      SharedPreferencesAsync().getString(_name(owner, lawyer));
  Future<void> write(String owner, String lawyer, String key) =>
      SharedPreferencesAsync().setString(_name(owner, lawyer), key);
  Future<void> remove(String owner, String lawyer) =>
      SharedPreferencesAsync().remove(_name(owner, lawyer));
}

class ConsultationRepository {
  ConsultationRepository(this.client, {RequestAttemptStore? attempts})
    : _attempts = attempts ?? RequestAttemptStore();
  final SupabaseClient client;
  final RequestAttemptStore _attempts;

  Future<String?> attempt(String owner, String lawyer) =>
      _attempts.read(owner, lawyer);

  /// An exact key match is authoritative. A missing row can still be in flight.
  Future<bool> reconcile(String owner, String lawyer) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    final key = await _attempts.read(owner, lawyer);
    if (key == null) return false;
    if (key == 'sent') {
      await _attempts.remove(owner, lawyer);
      return true;
    }
    final row = await client
        .from('consultation_requests')
        .select('id,lawyer_id')
        .eq('citizen_id', owner)
        .eq('idempotency_key', key)
        .maybeSingle()
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != owner) {
      throw StateError('Session changed');
    }
    if (row == null) return false;
    if (row['lawyer_id'] != lawyer || row['id'] is! String) {
      throw StateError('Attempt mismatch');
    }
    await _attempts.remove(owner, lawyer);
    return true;
  }

  /// Throws [RequestRefused] when nothing was sent. After any other error the
  /// request may have arrived; sending it again cannot make a second one.
  /// With [sharePhone] the lawyer sees the citizen's number after accepting.
  Future<RequestOutcome> submit(
    String owner,
    String lawyer,
    String purpose,
    String description, {
    List<String> articles = const [],
    bool sharePhone = false,
  }) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    final existing = await _attempts.read(owner, lawyer);
    if (existing == 'sent') throw StateError('Confirm previous request first');
    final key = existing ?? newId();
    if (existing == null) await _attempts.write(owner, lawyer, key);
    if (client.auth.currentSession?.user.id != owner) {
      throw StateError('Session changed');
    }
    final Object? result;
    try {
      result = await client
          .rpc<dynamic>(
            'submit_consultation_request',
            params: {
              'p_lawyer_id': lawyer,
              'p_purpose': purpose,
              'p_description': description,
              'p_citizen_shares_phone': sharePhone,
              'p_idempotency_key': key,
              'p_article_numbers': articles,
            },
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    } on PostgrestException catch (error) {
      if (!serverRefused(error)) rethrow;
      // The server also refuses the key of an earlier try when that one had
      // arrived with another text.
      if (existing != null && await reconcile(owner, lawyer)) {
        return RequestOutcome.earlierArrived;
      }
      await _attempts.remove(owner, lawyer);
      throw RequestRefused(requestRefusal(error.code));
    }
    if (result is! String ||
        result.isEmpty ||
        client.auth.currentSession?.user.id != owner) {
      throw StateError('Request unconfirmed');
    }
    await _attempts.remove(owner, lawyer);
    return RequestOutcome.sent;
  }
}
