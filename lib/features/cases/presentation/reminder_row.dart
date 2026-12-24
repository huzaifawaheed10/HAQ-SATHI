import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/feedback_states.dart';
import '../data/case_progress_repository.dart';
import '../data/phone_hearing_reminders.dart';
import '../domain/hearing_reminder.dart';
import '../domain/lawyer_case_draft.dart' show caseReminderOneDayBefore;

String _pick(bool ur, String en, String urdu) => ur ? urdu : en;

/// Whether this phone shows the reminders. Unknown counts as yes, so that the
/// card never warns without a reason.
final remindersAllowedProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    return await ref.watch(hearingRemindersProvider).allowed();
  } catch (_) {
    return true;
  }
}, retry: (_, _) => null);

/// Sets the reminders of this phone to those of [cases]. It never asks for
/// the permission. A failure is left out: the next look at Cases tries again.
Future<void> setPhoneReminders(
  HearingReminders reminders,
  Iterable<HearingReminder> due, {
  required bool ur,
}) async {
  try {
    await reminders.replaceAll(due.toList(), (
      // Neither the client nor the case: a locked phone shows this.
      title: _pick(ur, 'You have a hearing soon', 'آپ کی سماعت قریب ہے'),
      body: _pick(
        ur,
        'Open HaqSathi to see your cases.',
        'اپنے مقدمات دیکھنے کے لیے HaqSathi کھولیں۔',
      ),
      category: _pick(ur, 'Hearing reminders', 'سماعت کی یاد دہانیاں'),
    ));
  } catch (_) {}
}

/// The reminder of an open case with a hearing, switched on and off here.
class ReminderRow extends ConsumerStatefulWidget {
  const ReminderRow({
    super.key,
    required this.lawyerId,
    required this.caseId,
    required this.hearingAt,
    required this.minutesBefore,
    required this.onChanged,
  });
  final String lawyerId;
  final String caseId;
  final DateTime hearingAt;

  /// What the server holds. Null is no reminder.
  final int? minutesBefore;
  final VoidCallback onChanged;

  @override
  ConsumerState<ReminderRow> createState() => _ReminderRowState();
}

class _ReminderRowState extends ConsumerState<ReminderRow> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _set(int? minutes) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    var done = false;
    try {
      if (minutes != null) {
        await ref.read(hearingRemindersProvider).ask();
        if (!mounted) return;
        ref.invalidate(remindersAllowedProvider);
      }
      await ref
          .read(caseProgressRepositoryProvider)
          .setReminder(widget.lawyerId, widget.caseId, minutes);
      done = true;
    } catch (_) {
      // Said below. Another try is safe: it sets the same thing.
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = !done;
    });
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final on = widget.minutesBefore != null;
    final canSet =
        reminderTime(
          hearingAt: widget.hearingAt,
          minutesBefore: caseReminderOneDayBefore,
          now: DateTime.now(),
        ) !=
        null;
    // Less than a day before the hearing there is nothing left to switch.
    if (!on && !canSet) return const SizedBox.shrink();
    final blocked = on && ref.watch(remindersAllowedProvider).value == false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                on
                    ? _pick(
                        ur,
                        'Reminder: 1 day before the hearing',
                        'یاد دہانی: سماعت سے ایک دن پہلے',
                      )
                    : _pick(ur, 'No reminder', 'کوئی یاد دہانی نہیں'),
              ),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _set(on ? null : caseReminderOneDayBefore),
              child: Text(
                on
                    ? _pick(ur, 'Remove reminder', 'یاد دہانی ہٹائیں')
                    : _pick(ur, 'Remind me', 'یاد دہانی کرائیں'),
              ),
            ),
          ],
        ),
        if (_busy) const LinearProgressIndicator(),
        if (_failed)
          HaqActionNotice(
            message: _pick(
              ur,
              'The reminder was not changed. Please try again.',
              'یاد دہانی تبدیل نہیں ہوئی۔ دوبارہ کوشش کریں۔',
            ),
          ),
        if (blocked)
          Text(
            _pick(
              ur,
              "Notifications are off for HaqSathi, so this phone cannot remind you. Switch them on in the phone's settings.",
              'HaqSathi کے لیے اطلاعات بند ہیں، اس لیے یہ فون یاد دہانی نہیں کرا سکتا۔ فون کی سیٹنگز میں انہیں آن کریں۔',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }
}
