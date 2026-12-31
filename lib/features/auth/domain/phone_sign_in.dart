import 'authentication_repository.dart';
import 'mobile_number.dart';

/// Signing in with a code that comes by SMS.
abstract interface class PhoneSignInRepository {
  /// Asks for a new code. The server sends one a minute.
  Future<void> sendCode(MobileNumber number);

  /// The session arrives as a change of the [AuthenticationRepository].
  Future<void> signIn(MobileNumber number, String code);
}

/// Which ways to sign in the owner has switched on for the project.
abstract interface class SignInWaysRepository {
  Future<Set<AuthenticationProvider>> switchedOn();
}
