enum AccountRole { citizen, lawyer, admin }

enum LawyerStatus { pending, verified, rejected, suspended }

enum SocialProvider { google, facebook }

/// The signed-in login, before any application data is known.
final class AuthUser {
  const AuthUser({required this.id, this.email, this.method});

  final String id;
  final String? email;

  /// For example `google` or `email`.
  final String? method;

  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.id == id &&
      other.email == email &&
      other.method == method;

  @override
  int get hashCode => Object.hash(id, email, method);
}

/// Trusted account state from the server. Never derived from user metadata.
final class AccountStatus {
  const AccountStatus({
    required this.role,
    required this.isActive,
    required this.requiredConsentVersion,
    required this.hasCurrentConsent,
    this.lawyerStatus,
  });

  final AccountRole role;
  final bool isActive;
  final LawyerStatus? lawyerStatus;
  final String requiredConsentVersion;
  final bool hasCurrentConsent;
}

final class Session {
  const Session({required this.user, this.status, this.error});

  final AuthUser user;

  /// Null when the server could not be reached; see [error].
  final AccountStatus? status;
  final Object? error;
}

/// Which sign-in methods the project has switched on.
final class SignInMethods {
  const SignInMethods({required this.social, required this.email});

  final Set<SocialProvider> social;
  final bool email;
}

abstract interface class AuthRepository {
  Stream<AuthUser?> get userChanges;
  Stream<void> get passwordRecoveries;
  Future<SignInMethods> signInMethods();
  Future<void> signInWithEmail(String email, String password);

  /// Creates the account and signs in.
  Future<void> signUpWithEmail(String email, String password, String name);
  Future<void> signInWithProvider(SocialProvider provider);
  Future<void> sendPasswordReset(String email);
  Future<void> setNewPassword(String password);
  Future<AccountStatus> fetchStatus();
  Future<void> acceptConsent(String version);
  Future<void> deleteAccount();
  Future<void> signOut();
}
