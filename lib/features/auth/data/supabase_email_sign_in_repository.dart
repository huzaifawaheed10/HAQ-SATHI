import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/authentication_failure.dart';
import '../domain/email_sign_in.dart';
import 'supabase_authentication_repository.dart';

final emailSignInRepositoryProvider = Provider<EmailSignInRepository>(
  (ref) => SupabaseEmailSignInRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseEmailSignInRepository implements EmailSignInRepository {
  SupabaseEmailSignInRepository(this._client);
  final SupabaseClient _client;

  /// A right code signs in. It does so here and not in the app, which would
  /// leave the page before the new password is saved.
  late final _reset = GoTrueClient(
    url: '${Uri.parse(_client.rest.url).replace(path: '/auth/v1')}',
    headers: {'apikey': ?_client.auth.headers['apikey']},
    autoRefreshToken: false,
    flowType: AuthFlowType.implicit,
  );

  /// The server takes a code once. This one it took.
  (String, String)? _taken;

  @override
  Future<void> signUp(String email, String password) => _ask(() async {
    final answer = await _client.auth.signUp(email: email, password: password);
    // The project still asks for a confirmation by email.
    if (answer.session == null) {
      throw const AuthenticationFailure(
        AuthenticationFailureKind.emailNotConfirmed,
      );
    }
  });

  @override
  Future<void> signIn(String email, String password) => _ask(
    () => _client.auth.signInWithPassword(email: email, password: password),
  );

  @override
  Future<void> sendResetCode(String email) =>
      _ask(() => _reset.resetPasswordForEmail(email));

  @override
  Future<void> resetPassword(String email, String code, String password) async {
    if (_taken != (email, code)) {
      await _ask(
        () => _reset
            .verifyOTP(email: email, token: code, type: OtpType.recovery)
            .then((_) => _taken = (email, code)),
      );
    }
    await _ask(() async {
      try {
        await _reset.updateUser(UserAttributes(password: password));
      } on AuthException catch (error) {
        // It is the password already.
        if (error.code != 'same_password') rethrow;
      }
    });
    await signIn(email, password);
    _taken = null;
    unawaited(
      _reset.signOut(scope: SignOutScope.local).catchError((Object _) {}),
    );
  }

  Future<void> _ask(Future<void> Function() ask) async {
    try {
      await ask().timeout(requestLimit);
    } on AuthException catch (error) {
      final kind = switch (error.code) {
        'user_already_exists' ||
        'email_exists' => AuthenticationFailureKind.emailTaken,
        'weak_password' => AuthenticationFailureKind.weakPassword,
        'email_not_confirmed' => AuthenticationFailureKind.emailNotConfirmed,
        'email_address_invalid' ||
        'validation_failed' => AuthenticationFailureKind.wrongEmail,
        'email_provider_disabled' ||
        'signup_disabled' => AuthenticationFailureKind.notSetUp,
        _ => null,
      };
      throw kind == null
          ? mapSupabaseAuthenticationFailure(error)
          : AuthenticationFailure(kind);
    } catch (error) {
      throw mapSupabaseAuthenticationFailure(error);
    }
  }
}
