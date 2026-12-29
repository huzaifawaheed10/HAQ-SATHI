import 'dart:typed_data';

final class PendingApplication {
  const PendingApplication({
    required this.id,
    required this.license,
    required this.council,
    required this.submittedAt,
    this.name,
    this.city,
    this.education,
    this.areasEn = const [],
    this.areasUr = const [],
    this.barCardPath,
  });
  final String id;
  final String license;
  final String council;
  final DateTime submittedAt;
  final String? name;
  final String? city;
  final String? education;
  final List<String> areasEn;
  final List<String> areasUr;

  /// The photo of the bar card in the private storage.
  final String? barCardPath;

  List<String> areas({required bool ur}) => ur ? areasUr : areasEn;
}

/// What was decided about an application, and why.
typedef PastDecision = ({
  String? name,
  bool approved,
  String? reason,
  DateTime at,
});

abstract interface class AdminReviewRepository {
  Future<List<PendingApplication>> pending(String userId);

  /// The newest decisions first, at most [most].
  Future<List<PastDecision>> decisions(String userId, {int most = 5});

  /// The photo at [path]. Throws when it cannot be read.
  Future<Uint8List> barCard(String userId, String path);

  Future<void> decide(
    String userId,
    PendingApplication application, {
    required bool approve,
    String? reason,
  });
}
