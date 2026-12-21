import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/report_moderation.dart';

final reportModerationRepositoryProvider = Provider<ReportModerationRepository>(
  (ref) => const NotConnectedReportModerationRepository(),
);

/// Placeholder until the report RPCs are called from here. It fails explicitly
/// rather than returning fabricated reports or pretending an action succeeded.
final class NotConnectedReportModerationRepository
    implements ReportModerationRepository {
  const NotConnectedReportModerationRepository();

  @override
  Future<List<ModerationReport>> reports(String adminId) =>
      Future.error(const ModerationNotConnected());

  @override
  Future<void> resolve(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  }) => Future.error(const ModerationNotConnected());
}
