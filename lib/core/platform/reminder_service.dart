import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

final class HearingReminder {
  const HearingReminder({
    required this.caseId,
    required this.fireAt,
    required this.title,
    required this.body,
  });

  final String caseId;
  final DateTime fireAt;
  final String title;
  final String body;
}

/// Local hearing reminders. Nothing is sent to a server.
class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> _start() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
    _ready = true;
  }

  /// Call from the action that sets a reminder; may show the system prompt.
  Future<bool> requestPermission() async {
    try {
      await _start();
      return await _android?.requestNotificationsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  /// Replaces every scheduled reminder, so edited, closed and removed cases
  /// never leave a stale one behind.
  Future<void> replaceAll(Iterable<HearingReminder> reminders) async {
    try {
      await _start();
      await _plugin.cancelAll();
      final now = DateTime.now();
      var id = 0;
      for (final reminder in reminders) {
        if (!reminder.fireAt.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: id++,
          title: reminder.title,
          body: reminder.body,
          // An absolute instant, so the phone's time zone does not matter.
          scheduledDate: tz.TZDateTime.from(reminder.fireAt, tz.UTC),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'hearings',
              'Hearing reminders',
              importance: Importance.high,
              priority: Priority.high,
              // Case details stay hidden on a locked screen.
              visibility: NotificationVisibility.private,
            ),
          ),
          // Exact alarms need a permission Play restricts; minutes are enough.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {
      // The in-app hearing banner still works without notifications.
    }
  }

  Future<void> cancelAll() => replaceAll(const []);
}

final reminderServiceProvider = Provider((ref) => ReminderService());
