import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/domain/authentication_repository.dart';
import '../domain/citizen_profile.dart';

final citizenProfileRepositoryProvider = Provider<CitizenProfileRepository>(
  (ref) => SupabaseCitizenProfileRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseCitizenProfileRepository
    implements CitizenProfileRepository {
  const SupabaseCitizenProfileRepository(this._client);
  final SupabaseClient _client;

  Session _sessionFor(String userId) {
    final session = _client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != userId) {
      throw ProfileFailure.denied;
    }
    return session;
  }

  Future<T> _request<T>(
    String userId,
    PostgrestTransformBuilder<T> query,
  ) async {
    try {
      // Both contact RPCs infer the owner from auth.uid(). Bind this request
      // to the checked session even if the SDK switches users during dispatch.
      final session = _sessionFor(userId);
      final result = await query
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
      _sessionFor(userId);
      return result;
    } on ProfileFailure {
      rethrow;
    } on AuthException {
      throw ProfileFailure.denied;
    } on PostgrestException catch (error) {
      // By its words: with maybeSingle() the SDK replaces the code.
      if (error.message.contains('name cannot be changed')) {
        throw ProfileFailure.nameLocked;
      }
      if (const {
        '42501',
        '28000',
        '401',
        '403',
        '406',
        'PGRST116',
        'PGRST301',
      }.contains(error.code)) {
        throw ProfileFailure.denied;
      }
      throw ProfileFailure.unavailable;
    } on SocketException {
      throw ProfileFailure.offline;
    } on TimeoutException {
      throw ProfileFailure.offline;
    } catch (_) {
      throw ProfileFailure.unavailable;
    }
  }

  @override
  Future<CitizenProfile> load(String userId) async {
    final row = await _request(
      userId,
      _client
          .from('profiles')
          .select('user_id,display_name,city')
          .eq('user_id', userId)
          .maybeSingle(),
    );
    if (row == null || row['user_id'] != userId) throw ProfileFailure.denied;
    final contacts = await _request(
      userId,
      _client.rpc<dynamic>('get_my_contacts', params: const {}).maybeSingle(),
    );
    // A missing row is not equivalent to two intentionally empty numbers.
    if (contacts == null) throw ProfileFailure.denied;
    final identities = _sessionFor(userId).user.identities;
    final linkedProvider = switch (identities) {
      [UserIdentity(provider: 'google')] => AuthenticationProvider.google,
      [UserIdentity(provider: 'facebook')] => AuthenticationProvider.facebook,
      [UserIdentity(provider: 'phone')] => AuthenticationProvider.phone,
      [UserIdentity(provider: 'email')] => AuthenticationProvider.email,
      _ => null,
    };
    return CitizenProfile(
      displayName: _field(row, 'display_name'),
      city: _field(row, 'city'),
      phone: _field(contacts, 'phone'),
      emergencyPhone: _field(contacts, 'emergency_phone'),
      linkedProvider: linkedProvider,
    );
  }

  String? _field(PostgrestMap row, String key) {
    final value = row[key];
    if (!row.containsKey(key) || value is! String?) {
      throw ProfileFailure.unavailable;
    }
    return value;
  }

  @override
  Future<void> updateDetails(
    String userId, {
    required String? displayName,
    required String? city,
  }) async {
    final result = await _request(
      userId,
      _client
          .from('profiles')
          .update({'display_name': displayName, 'city': city})
          .eq('user_id', userId)
          .select('user_id')
          .maybeSingle(),
    );
    if (result == null || result['user_id'] != userId) {
      throw ProfileFailure.denied;
    }
  }

  @override
  Future<void> updateContacts(
    String userId, {
    required String? phone,
    required String? emergencyPhone,
  }) async {
    final result = await _request(
      userId,
      _client.rpc<dynamic>(
        'set_my_contacts',
        params: {'p_phone': phone, 'p_emergency_phone': emergencyPhone},
      ),
    );
    if (result != null) throw ProfileFailure.unavailable;
  }
}
