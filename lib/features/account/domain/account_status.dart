enum AccountRole { citizen, lawyer, admin }

enum LawyerApplicationStatus { pending, verified, rejected, suspended }

/// A server response, not a grant of database access.
final class AccountStatus {
  const AccountStatus({
    required this.role,
    required this.isActive,
    required this.lawyerStatus,
    required this.requiredConsentVersion,
    required this.hasCurrentConsent,
    this.hasAcceptedTerms = true,
  });

  final AccountRole role;
  final bool isActive;
  final LawyerApplicationStatus? lawyerStatus;
  final String requiredConsentVersion;
  final bool hasCurrentConsent;
  final bool hasAcceptedTerms;

  /// Two answers that say the same are equal, so a recheck that finds nothing
  /// new changes nothing in the app.
  @override
  bool operator ==(Object other) =>
      other is AccountStatus &&
      other.role == role &&
      other.isActive == isActive &&
      other.lawyerStatus == lawyerStatus &&
      other.requiredConsentVersion == requiredConsentVersion &&
      other.hasCurrentConsent == hasCurrentConsent &&
      other.hasAcceptedTerms == hasAcceptedTerms;

  @override
  int get hashCode => Object.hash(
    role,
    isActive,
    lawyerStatus,
    requiredConsentVersion,
    hasCurrentConsent,
    hasAcceptedTerms,
  );
}

/// The server gave no answer about the account: there was no connection, the
/// answer took too long, or it failed on the way. This says nothing about the
/// account itself.
final class AccountUnanswered implements Exception {
  const AccountUnanswered();
}

abstract interface class AccountStatusRepository {
  /// Throws [AccountUnanswered] when the server gave no answer. Every other
  /// error is an answer that gives no access.
  Future<AccountStatus> getMyAccountStatus();
}
