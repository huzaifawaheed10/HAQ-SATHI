enum ReportStatus { open, actionTaken, dismissed }

/// The two actions on an open report. Both go through admin_resolve_report.
enum ReportDecision { dismiss, suspend }

const reportResolutionReasonMaxLength = 1000;

/// Same rule as the server: 1 to 1000 characters after trimming.
bool isValidResolutionReason(String reason) {
  final length = reason.trim().runes.length;
  return length >= 1 && length <= reportResolutionReasonMaxLength;
}

final class ModerationReport {
  const ModerationReport({
    required this.id,
    required this.lawyerName,
    required this.reason,
    required this.status,
    required this.reportedAt,
    this.lawyerSuspended = false,
    this.reporters = 0,
    this.details,
  });

  final String id;

  /// Null when the reported lawyer has not given a name.
  final String? lawyerName;

  /// Whether the lawyer was already suspended when the list was loaded. The
  /// server then closes the report without suspending again.
  final bool lawyerSuspended;

  /// How many different people reported this lawyer, once they are three or
  /// more. Zero below that.
  final int reporters;
  final String reason;
  final String? details;
  final ReportStatus status;
  final DateTime reportedAt;
}

/// Why an action on a report did not go through, so the screen can say what
/// to do next.
enum ReportActionProblem {
  /// The server refused it, or it was never sent. Nothing was changed.
  notDone,

  /// It was sent but no answer came back, so it may have been done.
  unconfirmed,

  /// The report is no longer open. Nothing was changed by this action.
  alreadyResolved,
}

final class ReportActionFailure implements Exception {
  const ReportActionFailure(this.problem);
  final ReportActionProblem problem;

  @override
  String toString() => 'ReportActionFailure(${problem.name})';
}

/// What the server holds for a report after an unconfirmed action.
enum ReportCheck {
  /// The action was recorded.
  done,

  /// The report is still open, so the action was not recorded.
  stillOpen,

  /// The report was closed by another action, or is no longer available.
  resolvedOtherwise,
}

/// Report moderation contract. The server writes the decision and the audit
/// entry; the client never records a decision on its own.
abstract interface class ReportModerationRepository {
  /// Every report, open ones first, each group newest first.
  Future<List<ModerationReport>> reports(String adminId);

  /// Calls admin_resolve_report with the decision and reason. Throws
  /// [ReportActionFailure].
  Future<void> resolve(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  });

  /// Reads [report] again after an unconfirmed [resolve] with the same
  /// decision and reason. Throws [ReportActionFailure] when it cannot tell.
  Future<ReportCheck> check(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  });
}
