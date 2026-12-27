import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';
import '../domain/oauth_attempt.dart';

sealed class AuthenticationState {
  const AuthenticationState();
}

final class AuthenticationInitializing extends AuthenticationState {
  const AuthenticationInitializing();
}

final class AuthenticationUnauthenticated extends AuthenticationState {
  const AuthenticationUnauthenticated();
}

/// This represents an SDK session, not an authorized role or current consent.
final class AuthenticationAuthenticated extends AuthenticationState {
  const AuthenticationAuthenticated(this.identity, {this.attempt});
  final AuthenticationIdentity identity;
  final OAuthAttempt? attempt;
}

enum AuthenticationOperation { signIn, signOut }

final class AuthenticationInProgress extends AuthenticationState {
  const AuthenticationInProgress(this.operation);
  final AuthenticationOperation operation;
}

/// Opening an OAuth browser is not evidence of a successful sign-in. A new try
/// can be made at any time.
final class AuthenticationAwaitingProvider extends AuthenticationState {
  const AuthenticationAwaitingProvider(this.provider, {this.intent});
  final AuthenticationProvider provider;
  final RegistrationIntent? intent;
}

final class AuthenticationRecoverableFailure extends AuthenticationState {
  const AuthenticationRecoverableFailure(this.failure);
  final AuthenticationFailureKind failure;
}
