/// Safe categories only; SDK messages and credentials never cross this boundary.
enum AuthenticationFailureKind {
  invalidCredentials,
  network,
  rateLimited,
  sessionExpired,
  providerUnavailable,
  unexpected,
}

final class AuthenticationFailure implements Exception {
  const AuthenticationFailure(this.kind);

  final AuthenticationFailureKind kind;
}
