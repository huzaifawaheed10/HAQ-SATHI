import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('maps SDK codes without exposing internal messages', () {
    final cases = <Object, AuthenticationFailureKind>{
      const AuthException('private detail', code: 'invalid_credentials'):
          AuthenticationFailureKind.invalidCredentials,
      const AuthException('private detail', code: 'email_not_confirmed'):
          AuthenticationFailureKind.unexpected,
      const AuthException('private detail', statusCode: '429'):
          AuthenticationFailureKind.rateLimited,
      const AuthException('private detail', code: 'session_expired'):
          AuthenticationFailureKind.sessionExpired,
      AuthRetryableFetchException(message: 'private detail'):
          AuthenticationFailureKind.network,
      TimeoutException('private detail'): AuthenticationFailureKind.network,
      Exception('private detail'): AuthenticationFailureKind.unexpected,
    };
    for (final entry in cases.entries) {
      final result = mapSupabaseAuthenticationFailure(entry.key);
      expect(result.kind, entry.value);
      expect(result.toString(), isNot(contains('private detail')));
    }
  });
}
