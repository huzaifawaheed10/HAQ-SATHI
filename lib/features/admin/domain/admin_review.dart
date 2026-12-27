final class PendingApplication {
  const PendingApplication({
    required this.id,
    required this.license,
    required this.council,
    required this.submittedAt,
    this.name,
    this.city,
  });
  final String id;
  final String license;
  final String council;
  final DateTime submittedAt;
  final String? name;
  final String? city;
}

abstract interface class AdminReviewRepository {
  Future<List<PendingApplication>> pending(String userId);

  /// How many applications were rejected and not sent again.
  Future<int> rejectedCount(String userId);
  Future<void> decide(
    String userId,
    PendingApplication application, {
    required bool approve,
    String? reason,
  });
}
