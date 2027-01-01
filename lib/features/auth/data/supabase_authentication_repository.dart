import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';
import 'development_oauth_callback.dart';

final authenticationRepositoryProvider = Provider<AuthenticationRepository>(
  (ref) => SupabaseAuthenticationRepository(ref.watch(supabaseClientProvider)),
);

/// The name the sign-in provider gave, as a start for the name field. The
/// person can change it, and it grants nothing.
final suggestedNameProvider = Provider<String?>((ref) {
  try {
    final data = ref
        .watch(supabaseClientProvider)
        .auth
        .currentUser
        ?.userMetadata;
    final name = data?['full_name'] ?? data?['name'];
    return name is String && name.trim().isNotEmpty ? name.trim() : null;
  } catch (_) {
    return null;
  }
});

/// SDK exceptions are mapped by code/status only; their messages are discarded.
AuthenticationFailure mapSupabaseAuthenticationFailure(Object error) {
  if (error is AuthenticationFailure) return error;
  if (error is TimeoutException || error is AuthRetryableFetchException) {
    return const AuthenticationFailure(AuthenticationFailureKind.network);
  }
  if (error is AuthSessionMissingException ||
      error is AuthInvalidJwtException) {
    return const AuthenticationFailure(
      AuthenticationFailureKind.sessionExpired,
    );
  }
  if (error is AuthException) {
    if (error.statusCode == '429' ||
        const {'over_request_rate_limit'}.contains(error.code)) {
      return const AuthenticationFailure(AuthenticationFailureKind.rateLimited);
    }
    if (const {
      'session_expired',
      'session_not_found',
      'refresh_token_not_found',
      'refresh_token_already_used',
      'invalid_jwt',
    }.contains(error.code)) {
      return const AuthenticationFailure(
        AuthenticationFailureKind.sessionExpired,
      );
    }
    if (error.code == 'invalid_credentials') {
      return const AuthenticationFailure(
        AuthenticationFailureKind.invalidCredentials,
      );
    }
    if (const {
      'phone_provider_disabled',
      'provider_disabled',
    }.contains(error.code)) {
      return const AuthenticationFailure(AuthenticationFailureKind.notSetUp);
    }
    if (error.code == 'sms_send_failed') {
      return const AuthenticationFailure(AuthenticationFailureKind.smsNotSent);
    }
    if (error.code == 'otp_expired') {
      return const AuthenticationFailure(AuthenticationFailureKind.wrongCode);
    }
  }
  return const AuthenticationFailure(AuthenticationFailureKind.unexpected);
}

final class SupabaseAuthenticationRepository
    implements AuthenticationRepository {
  const SupabaseAuthenticationRepository(this._client, {this.launchOAuth});

  final SupabaseClient _client;

  /// An optional launcher allows adapter tests to avoid opening a browser.
  final Future<bool> Function(
    OAuthProvider provider,
    Map<String, String>? queryParams,
  )?
  launchOAuth;

  @override
  Stream<AuthenticationEvent> get changes => _client.auth.onAuthStateChange
      // Initialization is handled by restoreSession(), including refresh.
      .where((event) => event.event != AuthChangeEvent.initialSession)
      .map(_mapEvent)
      .transform(
        StreamTransformer<
          AuthenticationEvent,
          AuthenticationEvent
        >.fromHandlers(
          handleError: (Object error, StackTrace stackTrace, sink) {
            sink.addError(mapSupabaseAuthenticationFailure(error));
          },
        ),
      );

  AuthenticationEvent _mapEvent(AuthState event) {
    if (event.event == AuthChangeEvent.signedOut) {
      return switch (event.signOutReason) {
        SignOutReason.sessionExpired || SignOutReason.sessionMissing =>
          const AuthenticationEvent.sessionExpired(),
        _ => const AuthenticationEvent.signedOut(),
      };
    }
    final session = event.session;
    if (session == null) return const AuthenticationEvent.signedOut();
    if (session.isExpired) return const AuthenticationEvent.sessionExpired();
    return AuthenticationEvent.authenticated(
      _identity(session),
      isSignIn: event.event == AuthChangeEvent.signedIn,
    );
  }

  AuthenticationIdentity _identity(Session session) => AuthenticationIdentity(
    session.user.id,
    expiresAt: session.expiresAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            session.expiresAt! * 1000,
            isUtc: true,
          ),
  );

  @override
  Future<AuthenticationIdentity?> restoreSession() async {
    try {
      // Renewing an expired token goes to the server. An answer that comes
      // after the limit still arrives, as a change of the session.
      final session = await _client.auth.getSession().timeout(requestLimit);
      if (session == null) return null;
      if (session.isExpired) {
        throw const AuthenticationFailure(
          AuthenticationFailureKind.sessionExpired,
        );
      }
      return _identity(session);
    } catch (error) {
      throw mapSupabaseAuthenticationFailure(error);
    }
  }

  @override
  Future<void> startSignIn(AuthenticationProvider provider) async {
    try {
      final sdkProvider = switch (provider) {
        AuthenticationProvider.google => OAuthProvider.google,
        AuthenticationProvider.facebook => OAuthProvider.facebook,
        AuthenticationProvider.phone ||
        AuthenticationProvider.email => throw const AuthenticationFailure(
          AuthenticationFailureKind.providerUnavailable,
        ),
      };
      // Google's account list every time, so that the next person on the
      // phone can pick their own account.
      final query = provider == AuthenticationProvider.google
          ? {'prompt': 'select_account'}
          : null;
      final launched =
          await (launchOAuth?.call(sdkProvider, query) ??
              _client.auth.signInWithOAuth(
                sdkProvider,
                queryParams: query,
                redirectTo: androidOAuthRedirect(),
              ));
      if (!launched) {
        throw const AuthenticationFailure(
          AuthenticationFailureKind.providerUnavailable,
        );
      }
    } catch (error) {
      throw mapSupabaseAuthenticationFailure(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (error) {
      throw mapSupabaseAuthenticationFailure(error);
    }
  }
}
