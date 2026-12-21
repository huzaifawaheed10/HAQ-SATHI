import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final consultationRepositoryProvider = Provider<ConsultationRepository>(
  (ref) => ConsultationRepository(ref.watch(supabaseClientProvider)),
);

class ConsultationRepository {
  ConsultationRepository(this.client);
  final SupabaseClient client;

  String _marker(String owner, String lawyer) =>
      'request.attempt.$owner.$lawyer';
  Future<String?> attempt(String owner, String lawyer) =>
      SharedPreferencesAsync().getString(_marker(owner, lawyer));

  /// An exact key match is authoritative. A missing row can still be in flight.
  Future<bool> reconcile(String owner, String lawyer) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    final store = SharedPreferencesAsync();
    final marker = _marker(owner, lawyer);
    final key = await store.getString(marker);
    if (key == null) return false;
    if (key == 'sent') {
      await store.remove(marker);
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
    await store.remove(marker);
    return true;
  }

  String _newKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final s = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
  }

  Future<void> submit(
    String owner,
    String lawyer,
    String purpose,
    String description,
  ) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    final store = SharedPreferencesAsync();
    final marker = _marker(owner, lawyer);
    final existing = await store.getString(marker);
    if (existing == 'sent') throw StateError('Confirm previous request first');
    final key = existing ?? _newKey();
    if (existing == null) await store.setString(marker, key);
    if (client.auth.currentSession?.user.id != owner) {
      throw StateError('Session changed');
    }
    final result = await client
        .rpc<dynamic>(
          'submit_consultation_request',
          params: {
            'p_lawyer_id': lawyer,
            'p_purpose': purpose,
            'p_description': description,
            'p_citizen_shares_phone': false,
            'p_idempotency_key': key,
            'p_article_numbers': <String>[],
          },
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (result is! String ||
        result.isEmpty ||
        client.auth.currentSession?.user.id != owner) {
      throw StateError('Request unconfirmed');
    }
    await store.remove(marker);
  }
}
