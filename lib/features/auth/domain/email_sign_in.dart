import 'authentication_repository.dart';

/// Signing in with an email address and a password.
abstract interface class EmailSignInRepository {
  /// Makes an account and signs in at once, without a confirmation by email.
  /// The session arrives as a change of the [AuthenticationRepository].
  Future<void> signUp(String email, String password);

  Future<void> signIn(String email, String password);
}

/// The fewest characters of a new password.
const shortestPassword = 8;

/// Finds typing mistakes only. The server decides.
bool looksLikeEmail(String value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@.]+$').hasMatch(value);
