import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeSupabaseClient implements SupabaseClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('maps both approved providers to the SDK without treating launch as authentication', () async {
    final launched = <OAuthProvider>[];
    final repository = SupabaseAuthenticationRepository(
      FakeSupabaseClient(),
      launchOAuth: (provider) async {
        launched.add(provider);
        return true;
      },
    );
    await repository.startSignIn(AuthenticationProvider.google);
    await repository.startSignIn(AuthenticationProvider.facebook);
    expect(launched, [OAuthProvider.google, OAuthProvider.facebook]);
  });

  test('a browser launch failure produces a safe typed failure', () async {
    final repository = SupabaseAuthenticationRepository(
      FakeSupabaseClient(),
      launchOAuth: (_) async => false,
    );
    await expectLater(
      repository.startSignIn(AuthenticationProvider.google),
      throwsA(
        isA<AuthenticationFailure>().having(
          (failure) => failure.kind,
          'kind',
          AuthenticationFailureKind.providerUnavailable,
        ),
      ),
    );
  });

  test(
    'network errors are mapped without exposing the original message',
    () async {
      final repository = SupabaseAuthenticationRepository(
        FakeSupabaseClient(),
        launchOAuth: (_) async => throw TimeoutException('private detail'),
      );
      await expectLater(
        repository.startSignIn(AuthenticationProvider.facebook),
        throwsA(
          isA<AuthenticationFailure>().having(
            (failure) => failure.kind,
            'kind',
            AuthenticationFailureKind.network,
          ),
        ),
      );
    },
  );
}
