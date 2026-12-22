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

abstract interface class LawyerApplicationRepository {
  Future<LawyerApplication?> load(String userId);
  Future<void> submit(String userId, String license, String barCouncil);
}
