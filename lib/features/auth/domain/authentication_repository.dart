import 'authentication_failure.dart';

/// These are the only providers currently approved in FR-1.
enum AuthenticationProvider { google, facebook }

/// An SDK session identity only. It does not confer a role or consent.
final class AuthenticationIdentity {
  const AuthenticationIdentity(this.userId, {this.expiresAt});

  final String userId;
  final DateTime? expiresAt;
}

enum AuthenticationEventKind { authenticated, signedOut, sessionExpired }

final class AuthenticationEvent {
  const AuthenticationEvent.authenticated(AuthenticationIdentity this.identity)
    : kind = AuthenticationEventKind.authenticated;
  const AuthenticationEvent.signedOut()
    : kind = AuthenticationEventKind.signedOut,
      identity = null;
  const AuthenticationEvent.sessionExpired()
    : kind = AuthenticationEventKind.sessionExpired,
      identity = null;

  final AuthenticationEventKind kind;
  final AuthenticationIdentity? identity;
}

/// No passwords, tokens, account roles or editable user metadata are exposed.
abstract interface class AuthenticationRepository {
  Stream<AuthenticationEvent> get changes;

  Future<AuthenticationIdentity?> restoreSession();

  /// Starts the provider flow; authentication is confirmed only by a later event.
  Future<void> startSignIn(AuthenticationProvider provider);

  Future<void> signOut();
}

AuthenticationFailure safeAuthenticationFailure(Object error) =>
    error is AuthenticationFailure
    ? error
    : const AuthenticationFailure(AuthenticationFailureKind.unexpected);
