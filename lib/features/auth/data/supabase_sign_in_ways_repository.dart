import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';
import '../domain/phone_sign_in.dart';

final signInWaysRepositoryProvider = Provider<SignInWaysRepository>(
  (ref) => SupabaseSignInWaysRepository(ref.watch(supabaseClientProvider)),
);

/// The public settings of the sign-in server. The package has no call for them.
final class SupabaseSignInWaysRepository implements SignInWaysRepository {
  const SupabaseSignInWaysRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Set<AuthenticationProvider>> switchedOn() async {
    final client = HttpClient();
    try {
      final settings = await _read(client).timeout(requestLimit);
      if (settings case {'external': final Map<String, dynamic> ways}) {
        return {
          for (final way in AuthenticationProvider.values)
            if (ways[way.name] == true) way,
        };
      }
      throw const FormatException();
    } on IOException {
      throw const AuthenticationFailure(AuthenticationFailureKind.network);
    } on TimeoutException {
      throw const AuthenticationFailure(AuthenticationFailureKind.network);
    } catch (_) {
      throw const AuthenticationFailure(AuthenticationFailureKind.unexpected);
    } finally {
      client.close(force: true);
    }
  }

  Future<Object?> _read(HttpClient client) async {
    final server = Uri.parse(_client.rest.url);
    final request = await client.getUrl(
      server.replace(path: '/auth/v1/settings'),
    );
    if (_client.auth.headers['apikey'] case final key?) {
      request.headers.set('apikey', key);
    }
    final response = await request.close();
    final body = await utf8.decodeStream(response);
    if (response.statusCode != HttpStatus.ok) throw const FormatException();
    return jsonDecode(body);
  }
}
