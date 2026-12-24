import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/hearing_reminder.dart';

final hearingRemindersProvider = Provider<HearingReminders>(
  (ref) => PhoneHearingReminders(FlutterLocalNotificationsPlugin()),
);

/// Reminders through Android's notifications. Android may show them somewhat
/// later than the set time, because the app does not ask for exact alarms.
final class PhoneHearingReminders implements HearingReminders {
  PhoneHearingReminders(this._plugin);
  final FlutterLocalNotificationsPlugin _plugin;

  late final Future<void> _ready = _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
    ),
  );

  /// The last change, so that two of them never mix.
  Future<void> _last = Future.value();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();

  @override
  Future<bool> allowed() async {
    await _ready;
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> ask() async {
    await _ready;
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> replaceAll(
    List<HearingReminder> reminders,
    ReminderTexts texts,
  ) {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'hearing_reminders',
        texts.category,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    final change = _last.then((_) async {
      await _ready;
      await _plugin.cancelAll();
      for (final (id, reminder) in reminders.indexed) {
        await _plugin.zonedSchedule(
          id: id,
          title: texts.title,
          body: texts.body,
          scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    });
    _last = change.catchError((_) {});
    return change;
  }
}
