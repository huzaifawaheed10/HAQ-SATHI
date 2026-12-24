final class SuspendedLawyer {
  const SuspendedLawyer({
    required this.id,
    required this.license,
    required this.reason,
    this.name,
  });
  final String id;
  final String? name;
  final String license;

  /// Why an administrator suspended the lawyer.
  final String reason;
}

enum ReinstateProblem {
  /// The server refused it, or it was never sent. Nothing was changed.
  notDone,

  /// The lawyer has not accepted the current consent text, so they can come
  /// back but not be listed. Nothing was changed.
  cannotBeListed,

  /// It was sent but no answer came back, so it may have been done.
  unconfirmed,
}

final class ReinstateFailure implements Exception {
  const ReinstateFailure(this.problem);
  final ReinstateProblem problem;

  @override
  String toString() => 'ReinstateFailure(${problem.name})';
}

abstract interface class SuspendedLawyersRepository {
  Future<List<SuspendedLawyer>> suspended(String adminId);

  /// Lifts the suspension. [listed] shows the lawyer in Find a lawyer again.
  /// Throws [ReinstateFailure].
  Future<void> reinstate(
    String adminId,
    String lawyerId, {
    required String reason,
    required bool listed,
  });
}
