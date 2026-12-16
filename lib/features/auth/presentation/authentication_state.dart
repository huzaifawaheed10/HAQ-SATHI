import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';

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
  const AuthenticationAuthenticated(this.identity);
  final AuthenticationIdentity identity;
}

enum AuthenticationOperation { signIn, signOut }

final class AuthenticationInProgress extends AuthenticationState {
  const AuthenticationInProgress(this.operation);
  final AuthenticationOperation operation;
}

/// Opening an OAuth browser is not evidence of a successful sign-in.
final class AuthenticationAwaitingProvider extends AuthenticationState {
  const AuthenticationAwaitingProvider(this.provider);
  final AuthenticationProvider provider;
}

final class AuthenticationRecoverableFailure extends AuthenticationState {
  const AuthenticationRecoverableFailure(this.failure);
  final AuthenticationFailureKind failure;
}
