import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';

Map<String, dynamic> _row({
  Object? id = 'e1',
  Object? action = 'suspend_lawyer',
  Object? targetType = 'lawyer',
  Object? occurredAt = '2026-12-20T09:00:00Z',
  Object? reason = 'Fee dispute',
}) => {
  'event_id': id,
  'action': action,
  'target_type': targetType,
  'occurred_at': occurredAt,
  'reason': reason,
};

void main() {
  test('an empty result is an empty list', () {
    expect(parseAuditEvents(const []), isEmpty);
  });

  test('maps each server row without the actor id', () {
    final events = parseAuditEvents([_row(), _row(id: 'e2', reason: null)]);

    expect(events, hasLength(2));
    expect(events.first.id, 'e1');
    expect(events.first.action, 'suspend_lawyer');
    expect(events.first.targetType, 'lawyer');
    expect(events.first.occurredAt, DateTime.utc(2026, 12, 20, 9));
    expect(events.first.reason, 'Fee dispute');
    expect(events.last.reason, isNull);
  });

  test('a result that is not a list is rejected', () {
    expect(
      () => parseAuditEvents({'event_id': 'e1'}),
      throwsA(isA<FormatException>()),
    );
  });

  test('one bad row fails the whole list instead of showing a partial one', () {
    expect(
      () => parseAuditEvents([_row(), _row(id: 42)]),
      throwsA(isA<FormatException>()),
    );
  });

  test('a row with an unreadable time is rejected', () {
    expect(
      () => parseAuditEvents([_row(occurredAt: 'not a date')]),
      throwsA(isA<FormatException>()),
    );
  });

  test('a row with a non-text reason is rejected', () {
    expect(
      () => parseAuditEvents([_row(reason: 7)]),
      throwsA(isA<FormatException>()),
    );
  });

  test('the summary of the log has three figures, or it fails', () {
    const row = {
      'approvals_today': 3,
      'rejections_today': 1,
      'suspensions_this_week': 0,
    };
    expect(parseLogSummary([row]), (
      approvalsToday: 3,
      rejectionsToday: 1,
      suspensionsThisWeek: 0,
    ));
    for (final rows in [
      null,
      const <Object>[],
      [
        {...row, 'approvals_today': null},
      ],
    ]) {
      expect(() => parseLogSummary(rows), throwsFormatException);
    }
  });
}
