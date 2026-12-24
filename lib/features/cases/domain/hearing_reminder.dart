/// When the phone reminds the lawyer of one hearing.
typedef HearingReminder = ({String caseId, DateTime at});

/// What a notification says. Android shows [category] in its own settings,
/// where people can switch the reminders off.
typedef ReminderTexts = ({String title, String body, String category});

/// The time of a reminder, or null when there is none or it has passed.
DateTime? reminderTime({
  required DateTime? hearingAt,
  required int? minutesBefore,
  required DateTime now,
}) {
  if (hearingAt == null || minutesBefore == null) return null;
  final at = hearingAt.subtract(Duration(minutes: minutesBefore));
  return at.isAfter(now) ? at : null;
}

/// The reminders on this phone. They hold a time and nothing about the case,
/// because a notification can be read on a locked phone.
abstract interface class HearingReminders {
  /// Whether the phone shows notifications of this app.
  Future<bool> allowed();

  /// Asks for the permission if it is missing. The phone itself decides
  /// whether it still shows its question.
  Future<bool> ask();

  /// Sets exactly [reminders] and takes away every other one.
  Future<void> replaceAll(List<HearingReminder> reminders, ReminderTexts texts);
}
