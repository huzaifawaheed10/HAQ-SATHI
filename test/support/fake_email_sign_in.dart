import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/email_sign_in.dart';

/// The sign-in server as far as email addresses go.
final class FakeEmailSignIn implements EmailSignInRepository {
  final made = <(String, String)>[];
  final entered = <(String, String)>[];
  final codesSent = <String>[];
  final reset = <(String, String, String)>[];
  AuthenticationFailureKind? fails;

  @override
  Future<void> sendResetCode(String email) async {
    codesSent.add(email);
    if (fails case final kind?) throw AuthenticationFailure(kind);
  }

  @override
  Future<void> resetPassword(String email, String code, String password) async {
    reset.add((email, code, password));
    if (fails case final kind?) throw AuthenticationFailure(kind);
  }

  @override
  Future<void> signUp(String email, String password) async {
    made.add((email, password));
    if (fails case final kind?) throw AuthenticationFailure(kind);
  }

  @override
  Future<void> signIn(String email, String password) async {
    entered.add((email, password));
    if (fails case final kind?) throw AuthenticationFailure(kind);
  }
}
