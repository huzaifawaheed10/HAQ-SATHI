import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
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

/// The reminder of an open case with a hearing. [builder] puts the card
/// together with its entry for the three dots and with what there is to say.
class CaseReminder extends ConsumerStatefulWidget {
  const CaseReminder({
    super.key,
    required this.lawyerId,
    required this.caseId,
    required this.hearingAt,
    required this.minutesBefore,
    required this.onChanged,
    required this.builder,
  });
  final String lawyerId;
  final String caseId;

  /// Null when nothing is left to remind of.
  final DateTime? hearingAt;

  /// What the server holds. Null is no reminder.
  final int? minutesBefore;
  final VoidCallback onChanged;
  final Widget Function(HaqMenuItem? item, List<Widget> notices) builder;

  @override
  ConsumerState<CaseReminder> createState() => _CaseReminderState();
}

class _CaseReminderState extends ConsumerState<CaseReminder> {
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
    final text = AppLocalizations.of(context);
    final on = widget.minutesBefore != null;
    final canSet =
        reminderTime(
          hearingAt: widget.hearingAt,
          minutesBefore: caseReminderOneDayBefore,
          now: DateTime.now(),
        ) !=
        null;
    // Less than a day before the hearing there is nothing left to switch.
    final offered = widget.hearingAt != null && (on || canSet);
    final blocked =
        offered && on && ref.watch(remindersAllowedProvider).value == false;
    return widget.builder(
      !offered || _busy
          ? null
          : HaqMenuItem(
              on ? HaqIcons.alarmOff : HaqIcons.alarm,
              on ? text.caseReminderOff : text.caseReminderOn,
              () => _set(on ? null : caseReminderOneDayBefore),
            ),
      [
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
