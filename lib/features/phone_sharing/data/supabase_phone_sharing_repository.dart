import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/phone_sharing.dart';

final phoneSharingRepositoryProvider = Provider<PhoneSharingRepository>(
  (ref) => SupabasePhoneSharingRepository(ref.watch(supabaseClientProvider)),
);

/// Reads with get_my_phone_sharing, switches on with start_my_phone_sharing
/// and off with withdraw_my_phone_sharing. The first two are drafts in
/// supabase/drafts; until they are on the server, there is no sharing.
final class SupabasePhoneSharingRepository implements PhoneSharingRepository {
  const SupabasePhoneSharingRepository(this.client);
  final SupabaseClient client;

  /// PostgREST's answer for a function it does not know.
  static const _unknownFunction = 'PGRST202';

  Future<Object?> _call(
    String userId,
    String function,
    String requestId, {
    bool get = false,
  }) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != userId) {
      throw StateError('Session unavailable');
    }
    final Object? answer = await client
        .rpc<dynamic>(function, params: {'p_request_id': requestId}, get: get)
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != userId) {
      throw StateError('Session changed');
    }
    return answer;
  }

  @override
  Future<PhoneSharing?> load(String userId, String requestId) async {
    final Object? rows;
    try {
      rows = await _call(userId, 'get_my_phone_sharing', requestId, get: true);
    } on PostgrestException catch (error) {
      if (error.code == _unknownFunction) return null;
      rethrow;
    }
    if (rows case [
      {
        'can_share': final bool canShare,
        'has_phone': final bool hasPhone,
        'shares_phone': final bool sharesPhone,
        'other_phone': final String? otherPhone,
      },
    ]) {
      return PhoneSharing(
        canShare: canShare,
        hasPhone: hasPhone,
        sharesPhone: sharesPhone,
        otherPhone: otherPhone,
      );
    }
    // Without the rows: they can hold a phone number.
    throw const FormatException('Invalid phone sharing');
  }

  @override
  Future<void> setSharing(
    String userId,
    String requestId, {
    required bool share,
  }) => _call(
    userId,
    share ? 'start_my_phone_sharing' : 'withdraw_my_phone_sharing',
    requestId,
  );
}
