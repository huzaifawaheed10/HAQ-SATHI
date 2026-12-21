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
    this.details,
  });

  final String id;
  final String lawyerName;
  final String reason;
  final String? details;
  final ReportStatus status;
  final DateTime reportedAt;
}

/// Raised by repositories whose backend call does not exist yet.
final class ModerationNotConnected implements Exception {
  const ModerationNotConnected();
}

/// Report moderation contract. The server writes the decision and the audit
/// entry; the client never records a decision on its own.
abstract interface class ReportModerationRepository {
  Future<List<ModerationReport>> reports(String adminId);

  /// Calls admin_resolve_report with the decision and reason.
  Future<void> resolve(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  });
}
