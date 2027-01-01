import 'authentication_failure.dart';

/// The ways to sign in of FR-1.
enum AuthenticationProvider {
  google,
  facebook,

  /// With a code by SMS, on the page itself: see `PhoneSignInRepository`.
  phone,

  /// With a password, on the page itself: see `EmailSignInRepository`.
  email,
}

/// An SDK session identity only. It does not confer a role or consent.
final class AuthenticationIdentity {
  const AuthenticationIdentity(this.userId, {this.expiresAt});

  final String userId;
  final DateTime? expiresAt;
}

enum AuthenticationEventKind { authenticated, signedOut, sessionExpired }

final class AuthenticationEvent {
  const AuthenticationEvent.authenticated(
    AuthenticationIdentity this.identity, {
    this.isSignIn = true,
  }) : kind = AuthenticationEventKind.authenticated;
  const AuthenticationEvent.signedOut()
    : kind = AuthenticationEventKind.signedOut,
      identity = null,
      isSignIn = false;
  const AuthenticationEvent.sessionExpired()
    : kind = AuthenticationEventKind.sessionExpired,
      identity = null,
      isSignIn = false;

  final AuthenticationEventKind kind;
  final AuthenticationIdentity? identity;

  /// Refresh and other SDK events do not prove a new OAuth return.
  final bool isSignIn;
}

/// No passwords, tokens, account roles or editable user metadata are exposed.
abstract interface class AuthenticationRepository {
  Stream<AuthenticationEvent> get changes;

  Future<AuthenticationIdentity?> restoreSession();

  /// Opens the page of Google or Facebook; authentication is confirmed only by a
  /// later event.
  Future<void> startSignIn(AuthenticationProvider provider);

  Future<void> signOut();
}

AuthenticationFailure safeAuthenticationFailure(Object error) =>
    error is AuthenticationFailure
    ? error
    : const AuthenticationFailure(AuthenticationFailureKind.unexpected);
