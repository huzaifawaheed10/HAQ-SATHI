enum ApplicationStatus { pending, rejected }

final class LawyerApplication {
  const LawyerApplication({
    required this.status,
    required this.license,
    required this.barCouncil,
    this.rejectionReason,
    this.submittedAt,
    this.reviewedAt,
  });
  final ApplicationStatus status;
  final String license;
  final String barCouncil;
  final String? rejectionReason;

  /// When the current application was submitted, as the server recorded it.
  final DateTime? submittedAt;

  /// When an administrator reviewed it, as the server recorded it. The server
  /// sends none while the application is pending.
  final DateTime? reviewedAt;
}

bool validApplicationField(String value, int maximum) {
  final trimmed = value.trim();
  return trimmed.isNotEmpty &&
      trimmed.runes.length <= maximum &&
      !trimmed.contains(RegExp(r'[\x00-\x1f]'));
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// The server refuses an application without a name by the same rule.
bool validFullName(String value) =>
    validApplicationField(value, 120) && value.contains(_letter);

abstract interface class LawyerApplicationRepository {
  Future<LawyerApplication?> load(String userId);

  /// The name in the applicant's profile. Null when none is saved.
  Future<String?> savedName(String userId);

  /// Saves the name and the application together, or neither.
  Future<void> submit(
    String userId, {
    required String fullName,
    required String license,
    required String barCouncil,
  });
}
