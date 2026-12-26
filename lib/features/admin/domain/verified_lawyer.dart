final class VerifiedLawyer {
  const VerifiedLawyer({
    required this.id,
    required this.license,
    this.name,
    this.city,
  });
  final String id;
  final String? name;
  final String license;
  final String? city;

  /// Whether the typed words are in the name, the licence or the city.
  bool matches(String query) {
    final wanted = query.trim().toLowerCase();
    return [
      name,
      license,
      city,
    ].any((part) => (part ?? '').toLowerCase().contains(wanted));
  }
}

enum SuspendProblem {
  /// The server refused it, or it was never sent. Nothing was changed.
  notDone,

  /// It was sent but no answer came back, so it may have been done.
  unconfirmed,
}

final class SuspendFailure implements Exception {
  const SuspendFailure(this.problem);
  final SuspendProblem problem;

  @override
  String toString() => 'SuspendFailure(${problem.name})';
}

abstract interface class VerifiedLawyersRepository {
  Future<List<VerifiedLawyer>> verified(String adminId);

  /// Throws [SuspendFailure].
  Future<void> suspend(
    String adminId,
    String lawyerId, {
    required String reason,
  });
}
