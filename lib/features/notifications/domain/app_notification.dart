enum NotificationKind {
  lawyerApplicationDecided('lawyer_application_decided'),
  consultationReceived('consultation_received'),
  consultationDecided('consultation_decided'),
  consultationCancelled('consultation_cancelled'),
  caseShared('case_shared'),
  caseSharingWithdrawn('case_sharing_withdrawn'),
  caseStageChanged('case_stage_changed'),
  caseUpdateShared('case_update_shared');

  const NotificationKind(this.wire);

  final String wire;
}

final class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.createdAt,
    required this.isRead,
    this.relatedId,
  });

  final String id;
  final NotificationKind kind;
  final DateTime createdAt;
  final bool isRead;
  final String? relatedId;
}

abstract interface class NotificationRepository {
  Future<List<AppNotification>> latest();
  Future<void> markAllRead(String userId);
}
