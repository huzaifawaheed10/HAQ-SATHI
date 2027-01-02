import 'authentication_repository.dart';

/// Signing in with an email address and a password.
abstract interface class EmailSignInRepository {
  /// Makes an account and signs in at once, without a confirmation by email.
  /// The session arrives as a change of the [AuthenticationRepository].
  Future<void> signUp(String email, String password);

  Future<void> signIn(String email, String password);

  /// Sends a code for a new password. The server does not say whether the
  /// address has an account.
  Future<void> sendResetCode(String email);

  /// Saves the new [password] and signs in with it. After a failure it can be
  /// called again with the same [code].
  Future<void> resetPassword(String email, String code, String password);
}

/// The fewest characters of a new password.
const shortestPassword = 8;

/// Finds typing mistakes only. The server decides.
bool looksLikeEmail(String value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@.]+$').hasMatch(value);
