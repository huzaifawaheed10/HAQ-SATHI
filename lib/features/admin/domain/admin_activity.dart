/// One row from admin_get_audit_events. Actor ids are not shown on screen.
final class AuditEvent {
  const AuditEvent({
    required this.id,
    required this.action,
    required this.targetType,
    required this.occurredAt,
    this.reason,
  });

  final String id;
  final String action;
  final String targetType;
  final DateTime occurredAt;
  final String? reason;
}

/// Read-only recent admin activity from the server audit log.
abstract interface class AdminActivityRepository {
  Future<List<AuditEvent>> recent(String adminId);
}

/// Checks every row from admin_get_audit_events. One bad row fails the whole
/// list, so the screen never shows a partial or invented entry.
List<AuditEvent> parseAuditEvents(Object? rows) {
  if (rows is! List) throw const FormatException('Invalid activity list');
  return List.unmodifiable(
    rows.map((row) {
      if (row is! Map<String, dynamic>) {
        throw const FormatException('Invalid activity item');
      }
      final id = row['event_id'];
      final action = row['action'];
      final targetType = row['target_type'];
      final occurred = row['occurred_at'];
      final reason = row['reason'];
      if (id is! String ||
          action is! String ||
          targetType is! String ||
          occurred is! String ||
          (reason != null && reason is! String)) {
        throw const FormatException('Invalid activity item');
      }
      final date = DateTime.tryParse(occurred);
      if (date == null) throw const FormatException('Invalid activity item');
      return AuditEvent(
        id: id,
        action: action,
        targetType: targetType,
        occurredAt: date,
        reason: reason as String?,
      );
    }),
  );
}
