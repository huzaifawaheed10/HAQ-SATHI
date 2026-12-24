import 'package:haqsathi/features/cases/domain/hearing_reminder.dart';

/// Keeps what the phone would be told.
final class FakeHearingReminders implements HearingReminders {
  bool isAllowed = true;
  int asked = 0;

  /// The last set of reminders, or null while none was given.
  List<HearingReminder>? set;
  String shown = '';

  @override
  Future<bool> allowed() async => isAllowed;

  @override
  Future<bool> ask() async {
    asked++;
    return isAllowed;
  }

  @override
  Future<void> replaceAll(
    List<HearingReminder> reminders,
    ReminderTexts texts,
  ) async {
    set = reminders;
    shown = '${texts.title} ${texts.body} ${texts.category}';
  }
}
