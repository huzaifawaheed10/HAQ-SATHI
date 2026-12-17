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
  });

  final AccountRole role;
  final bool isActive;
  final LawyerApplicationStatus? lawyerStatus;
  final String requiredConsentVersion;
  final bool hasCurrentConsent;
}

abstract interface class AccountStatusRepository {
  Future<AccountStatus> getMyAccountStatus();
}
