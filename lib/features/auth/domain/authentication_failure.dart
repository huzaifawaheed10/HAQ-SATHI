/// Safe categories only; SDK messages and credentials never cross this boundary.
enum AuthenticationFailureKind {
  invalidCredentials,
  network,
  rateLimited,
  sessionExpired,
  providerUnavailable,

  /// The owner has not switched this way to sign in on.
  notSetUp,
  smsNotSent,

  /// The code of the SMS is wrong or too old.
  wrongCode,

  /// The address is not one that can get an account.
  wrongEmail,

  /// The address already has an account.
  emailTaken,
  weakPassword,

  /// The server still waits for a confirmation by email.
  emailNotConfirmed,
  unexpected,
}

final class AuthenticationFailure implements Exception {
  const AuthenticationFailure(this.kind);

  final AuthenticationFailureKind kind;
}
