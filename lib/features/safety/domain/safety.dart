/// The person meant, named by what connects the two. The app never names them
/// by their own id.
sealed class SafetyTarget {
  const SafetyTarget(this.id);
  final String id;
}

final class RequestTarget extends SafetyTarget {
  const RequestTarget(super.id);
}

final class CaseTarget extends SafetyTarget {
  const CaseTarget(super.id);
}

/// A lawyer's public profile.
final class LawyerTarget extends SafetyTarget {
  const LawyerTarget(super.id);
}

final class BlockedPerson {
  const BlockedPerson({required this.userId, this.name});
  final String userId;
  final String? name;
}

enum SafetyProblem {
  /// A report about this person is still open.
  alreadyReported,

  /// The person has no account any more.
  nobodyThere,

  /// The server said no; nothing changed.
  refused,

  /// Without a clear answer.
  unconfirmed,
}

final class SafetyFailure implements Exception {
  const SafetyFailure(this.problem);
  final SafetyProblem problem;
}
