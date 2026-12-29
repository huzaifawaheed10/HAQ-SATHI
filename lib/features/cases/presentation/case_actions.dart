import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/action_step.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/case_progress_repository.dart';
import '../domain/case_fee.dart';
import '../domain/case_progress.dart';
import '../domain/lawyer_case_draft.dart' show CaseType;

String _pick(bool ur, String en, String urdu) => ur ? urdu : en;

String caseStageLabel(CaseStage stage, bool ur) => switch (stage) {
  CaseStage.filed => _pick(ur, 'Filed', 'دائر'),
  CaseStage.hearing => _pick(ur, 'Hearing', 'سماعت'),
  CaseStage.evidence => _pick(ur, 'Evidence', 'شہادت'),
  CaseStage.arguments => _pick(ur, 'Arguments', 'دلائل'),
  CaseStage.judgment => _pick(ur, 'Judgment', 'فیصلہ'),
  CaseStage.closed => _pick(ur, 'Closed', 'بند'),
};

String caseTypeLabel(CaseType type, bool ur) => switch (type) {
  CaseType.criminal => _pick(ur, 'Criminal', 'فوجداری'),
  CaseType.family => _pick(ur, 'Family', 'خاندانی'),
  CaseType.property => _pick(ur, 'Property', 'جائیداد'),
  CaseType.labour => _pick(ur, 'Labour', 'لیبر'),
  CaseType.civil => _pick(ur, 'Civil', 'دیوانی'),
};

String feeStatusLabel(FeeStatus status, bool ur) => switch (status) {
  FeeStatus.unpaid => _pick(ur, 'Unpaid', 'غیر ادا شدہ'),
  FeeStatus.paid => _pick(ur, 'Paid', 'ادا شدہ'),
  FeeStatus.free => _pick(ur, 'Free', 'مفت'),
};

String markPaidLabel(bool ur) => _pick(ur, 'Mark Paid', 'ادائیگی درج کریں');

/// A date and time on a case. In Urdu, the isolate keeps the English date in
/// one piece; without it the day is drawn on the other side of the month.
String caseDateLabel(DateTime value, bool ur) {
  final date = DateFormat('d MMM yyyy, h:mm a').format(value.toLocal());
  return ur ? isolated(date) : date;
}

/// What a lawyer can do with a saved case: move it to the next stage, read the
/// updates and stop sharing it. [onChanged] runs when the list of cases may no
/// longer show what the server holds.
final class CaseActions {
  const CaseActions({
    required this.ref,
    required this.lawyerId,
    required this.caseId,
    required this.title,
    required this.stage,
    required this.sharing,
    required this.onChanged,
  });

  final WidgetRef ref;
  final String lawyerId;
  final String caseId;
  final String title;
  final CaseStage stage;
  final CaseSharing sharing;
  final VoidCallback onChanged;

  void askToMove(BuildContext context, CaseStage next) {
    final repository = ref.read(caseProgressRepositoryProvider);
    final ur = isUrduContext(context);
    final closes = next == CaseStage.closed;
    final from = caseStageLabel(stage, ur);
    final to = caseStageLabel(next, ur);
    showDialog<void>(
      context: context,
      builder: (_) => _ConfirmActionDialog(
        question: closes
            ? _pick(ur, 'Close this case?', 'یہ مقدمہ بند کریں؟')
            : _pick(ur, 'Move to next stage?', 'اگلے مرحلے میں لے جائیں؟'),
        caseTitle: title,
        effects: [
          _pick(
            ur,
            'This case moves from $from to $to. A stage cannot be moved back.',
            'یہ مقدمہ "$from" سے "$to" کے مرحلے میں چلا جائے گا۔ مرحلہ واپس نہیں کیا جا سکتا۔',
          ),
          if (sharing == CaseSharing.shared)
            _pick(
              ur,
              'The client sees the new stage in their History.',
              'موکل نیا مرحلہ اپنی تاریخ میں دیکھے گا۔',
            ),
          if (closes)
            _pick(
              ur,
              'Closing marks the case as done, and no more updates can be added.',
              'بند کرنے سے مقدمہ مکمل شمار ہوگا اور مزید اپڈیٹ شامل نہیں کی جا سکے گی۔',
            ),
        ],
        confirm: closes
            ? _pick(ur, 'Close case', 'مقدمہ بند کریں')
            : _pick(ur, 'Move', 'منتقل کریں'),
        leave: _backToCases(ur),
        success: closes
            ? _pick(ur, 'Case closed.', 'مقدمہ بند کر دیا گیا۔')
            : _pick(
                ur,
                'Case moved to $to.',
                'مقدمہ "$to" کے مرحلے میں چلا گیا۔',
              ),
        message: (step) => switch (step) {
          ActionStep.ready || ActionStep.sending => null,
          ActionStep.notDone => _pick(
            ur,
            'Not done. The stage was not changed. Try again.',
            'کارروائی نہیں ہوئی۔ مرحلہ تبدیل نہیں ہوا۔ دوبارہ کوشش کریں۔',
          ),
          ActionStep.unconfirmed || ActionStep.checking => _pick(
            ur,
            'Could not confirm. The case may have moved. Check it before you try again.',
            'تصدیق نہیں ہو سکی۔ ممکن ہے مقدمہ اگلے مرحلے میں جا چکا ہو۔ دوبارہ کوشش سے پہلے مقدمہ چیک کریں۔',
          ),
          ActionStep.checkFailed => caseCheckFailedText(ur),
          ActionStep.checkedNotDone => _pick(
            ur,
            'Not done. The case is still at $from, so you can try again.',
            'کارروائی نہیں ہوئی۔ مقدمہ ابھی "$from" کے مرحلے پر ہے، اس لیے آپ دوبارہ کوشش کر سکتے ہیں۔',
          ),
          ActionStep.overtaken => _pick(
            ur,
            'Not done. This case has changed since the list was loaded. Go back to see its current stage.',
            'کارروائی نہیں ہوئی۔ فہرست لوڈ ہونے کے بعد یہ مقدمہ بدل چکا ہے۔ موجودہ مرحلہ دیکھنے کے لیے واپس جائیں۔',
          ),
        },
        send: () => repository.moveToNextStage(lawyerId, caseId, stage),
        check: () async {
          final now = await repository.stageOf(lawyerId, caseId);
          if (now == next) return null;
          return now == stage
              ? ActionStep.checkedNotDone
              : ActionStep.overtaken;
        },
        onChanged: onChanged,
      ),
    );
  }

  void askToStopSharing(BuildContext context) {
    final repository = ref.read(caseProgressRepositoryProvider);
    final ur = isUrduContext(context);
    showDialog<void>(
      context: context,
      builder: (_) => _ConfirmActionDialog(
        question: _pick(
          ur,
          'Stop sharing this case?',
          'یہ مقدمہ شیئر کرنا روک دیں؟',
        ),
        caseTitle: title,
        effects: [
          _pick(
            ur,
            'The client will keep the history and updates already shared and may have saved or copied them. No future case changes or updates will be shared.',
            'جو تاریخ اور اپڈیٹس پہلے شیئر ہو چکی ہیں وہ موکل کے پاس رہیں گی، اور ممکن ہے موکل انہیں محفوظ یا کاپی کر چکا ہو۔ آئندہ مقدمے کی کوئی تبدیلی یا اپڈیٹ شیئر نہیں ہوگی۔',
          ),
        ],
        confirm: _pick(ur, 'Stop sharing', 'شیئرنگ روکیں'),
        leave: _backToCases(ur),
        success: _pick(ur, 'Sharing stopped.', 'شیئرنگ روک دی گئی۔'),
        message: (step) => switch (step) {
          ActionStep.ready || ActionStep.sending => null,
          ActionStep.notDone || ActionStep.overtaken => _pick(
            ur,
            'Not done. The case is still shared. Try again.',
            'کارروائی نہیں ہوئی۔ مقدمہ ابھی شیئر ہے۔ دوبارہ کوشش کریں۔',
          ),
          ActionStep.unconfirmed || ActionStep.checking => _pick(
            ur,
            'Could not confirm. Sharing may have stopped. Check the case before you try again.',
            'تصدیق نہیں ہو سکی۔ ممکن ہے شیئرنگ رک چکی ہو۔ دوبارہ کوشش سے پہلے مقدمہ چیک کریں۔',
          ),
          ActionStep.checkFailed => caseCheckFailedText(ur),
          ActionStep.checkedNotDone => _pick(
            ur,
            'Not done. The case is still shared, so you can try again.',
            'کارروائی نہیں ہوئی۔ مقدمہ ابھی شیئر ہے، اس لیے آپ دوبارہ کوشش کر سکتے ہیں۔',
          ),
        },
        send: () => repository.stopSharing(lawyerId, caseId),
        check: () async => await repository.isShared(lawyerId, caseId)
            ? ActionStep.checkedNotDone
            : null,
        onChanged: onChanged,
      ),
    );
  }

  void showUpdates(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // A long list fills the screen and leaves nothing beside it to tap.
      showDragHandle: true,
      builder: (_) =>
          _SavedUpdatesSheet(lawyerId: lawyerId, caseId: caseId, title: title),
    );
  }
}

/// The fee of a case and whether it is paid.
class CaseFeeLine extends StatelessWidget {
  const CaseFeeLine({super.key, required this.paisa, required this.status});
  final int paisa;
  final FeeStatus status;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    return Text.rich(
      style: Theme.of(context).textTheme.bodySmall!
          .copyWith(color: HaqPalette.of(context).mute),
      TextSpan(
        text: _pick(ur, 'Fee: ', 'فیس: '),
        children: [
          if (status != FeeStatus.free)
            TextSpan(text: '${rupeesLabel(paisa)} · '),
          TextSpan(
            text: feeStatusLabel(status, ur),
            style: status == FeeStatus.unpaid
                ? TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

/// Asks before an unpaid fee is recorded as received. [onChanged] runs when
/// the fee may no longer be what the screen behind the question shows.
void showMarkPaidDialog(
  BuildContext context,
  WidgetRef ref, {
  required String lawyerId,
  required String caseId,
  required String title,
  required int feePaisa,
  required VoidCallback onChanged,
}) {
  final repository = ref.read(caseProgressRepositoryProvider);
  final ur = isUrduContext(context);
  final amount = rupeesLabel(feePaisa);
  showDialog<void>(
    context: context,
    builder: (_) => _ConfirmActionDialog(
      question: _pick(ur, 'Mark this fee as paid?', 'ادائیگی درج کریں؟'),
      caseTitle: title,
      effects: [
        _pick(
          ur,
          '$amount will be recorded as received. This cannot be undone.',
          '$amount وصول ہونے کے طور پر درج ہوگا۔ یہ واپس نہیں کیا جا سکتا۔',
        ),
      ],
      confirm: markPaidLabel(ur),
      leave: _pick(ur, 'Close', 'بند کریں'),
      success: _pick(ur, 'Fee marked as paid.', 'فیس ادا شدہ درج ہو گئی۔'),
      message: (step) => switch (step) {
        ActionStep.ready || ActionStep.sending => null,
        ActionStep.notDone => _pick(
          ur,
          'Not done. The payment was not recorded. Try again.',
          'کارروائی نہیں ہوئی۔ ادائیگی درج نہیں ہوئی۔ دوبارہ کوشش کریں۔',
        ),
        ActionStep.unconfirmed || ActionStep.checking => _pick(
          ur,
          'Could not confirm. The payment may have been recorded. Check the case before you try again.',
          'تصدیق نہیں ہو سکی۔ ممکن ہے ادائیگی درج ہو چکی ہو۔ دوبارہ کوشش سے پہلے مقدمہ چیک کریں۔',
        ),
        ActionStep.checkFailed => caseCheckFailedText(ur),
        ActionStep.checkedNotDone => _pick(
          ur,
          'Not done. The fee is still unpaid, so you can try again.',
          'کارروائی نہیں ہوئی۔ فیس ابھی ادا شدہ نہیں، اس لیے آپ دوبارہ کوشش کر سکتے ہیں۔',
        ),
        ActionStep.overtaken => _pick(
          ur,
          'Not done. This fee was already marked as paid.',
          'کارروائی نہیں ہوئی۔ یہ فیس پہلے ہی ادا شدہ درج ہے۔',
        ),
      },
      send: () => repository.markPaid(lawyerId, caseId),
      check: () async => await repository.isPaid(lawyerId, caseId)
          ? null
          : ActionStep.checkedNotDone,
      onChanged: onChanged,
    ),
  );
}

/// Where an action stands after it failed with [error].
ActionStep stepAfterCaseAction(Object error) => switch (error) {
  CaseActionFailure(
    problem: CaseActionProblem.notDone || CaseActionProblem.blocked,
  ) =>
    ActionStep.notDone,
  CaseActionFailure(problem: CaseActionProblem.outdated) =>
    ActionStep.overtaken,
  _ => ActionStep.unconfirmed,
};

/// [message] for the current step, with the check that an unconfirmed action
/// needs before another try.
class CaseNotice extends StatelessWidget {
  const CaseNotice({
    super.key,
    required this.message,
    required this.step,
    required this.onCheck,
  });
  final String message;
  final ActionStep step;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    final offersCheck = step.mustCheck || step == ActionStep.checking;
    return HaqActionNotice(
      message: message,
      actionLabel: offersCheck
          ? _pick(isUrduContext(context), 'Check case', 'مقدمہ چیک کریں')
          : null,
      onAction: step.mustCheck ? onCheck : null,
    );
  }
}

String caseCheckFailedText(bool ur) => _pick(
  ur,
  'Still could not confirm. Check your connection, then check the case again.',
  'اب بھی تصدیق نہیں ہو سکی۔ کنکشن دیکھیں، پھر مقدمہ دوبارہ چیک کریں۔',
);

String _backToCases(bool ur) =>
    _pick(ur, 'Back to cases', 'مقدمات پر واپس جائیں');

/// Asks before an action on a case that cannot be taken back. It closes with
/// [success] only when the server has confirmed the action.
class _ConfirmActionDialog extends StatefulWidget {
  const _ConfirmActionDialog({
    required this.question,
    required this.caseTitle,
    required this.effects,
    required this.confirm,
    required this.leave,
    required this.success,
    required this.message,
    required this.send,
    required this.check,
    required this.onChanged,
  });
  final String question;
  final String caseTitle;

  /// What confirming will do.
  final List<String> effects;
  final String confirm;

  /// Leaves the question when there is nothing more to try in it.
  final String leave;
  final String success;
  final String? Function(ActionStep step) message;
  final Future<void> Function() send;

  /// Reads the case again after an unconfirmed action: null when the action
  /// was done, otherwise the step it leaves. Throws when it cannot tell.
  final Future<ActionStep?> Function() check;
  final VoidCallback onChanged;

  @override
  State<_ConfirmActionDialog> createState() => _ConfirmActionDialogState();
}

class _ConfirmActionDialogState extends State<_ConfirmActionDialog> {
  ActionStep _step = ActionStep.ready;

  Future<void> _send() async {
    if (!_step.isOpen) return;
    setState(() => _step = ActionStep.sending);
    try {
      await widget.send();
      if (mounted) _finish();
    } catch (error) {
      if (mounted) _stop(stepAfterCaseAction(error));
    }
  }

  Future<void> _check() async {
    if (!_step.mustCheck) return;
    setState(() => _step = ActionStep.checking);
    try {
      final step = await widget.check();
      if (!mounted) return;
      step == null ? _finish() : _stop(step);
    } catch (_) {
      // No answer: another try stays blocked.
      if (mounted) _stop(ActionStep.checkFailed);
    }
  }

  void _stop(ActionStep step) {
    setState(() => _step = step);
    if (step == ActionStep.overtaken) widget.onChanged();
  }

  void _finish() {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(widget.success)));
    widget.onChanged();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    // An action on its way keeps the question open, so its answer is seen.
    canPop: !_step.isWaiting,
    onPopInvokedWithResult: (didPop, _) {
      // Leaving without a check: the reloaded list shows what was saved.
      if (didPop && _step.mustCheck) widget.onChanged();
    },
    child: AlertDialog(
      scrollable: true,
      title: Text(widget.question),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Text(
            isolated(widget.caseTitle),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final effect in widget.effects) Text(effect),
          if (_step.isWaiting) const LinearProgressIndicator(),
          if (widget.message(_step) case final message?)
            CaseNotice(message: message, step: _step, onCheck: _check),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _step.isWaiting ? null : () => Navigator.pop(context),
          child: Text(
            _step.mustCheck || _step == ActionStep.overtaken
                ? widget.leave
                : _pick(isUrduContext(context), 'Cancel', 'منسوخ'),
          ),
        ),
        if (_step != ActionStep.overtaken)
          FilledButton(
            onPressed: _step.isOpen ? _send : null,
            child: Text(widget.confirm),
          ),
      ],
    ),
  );
}

/// The saved updates of a case. They are read each time the sheet opens, so it
/// shows only what the server holds.
final _savedUpdatesProvider = FutureProvider.autoDispose
    .family<List<SavedCaseUpdate>, ({String lawyerId, String caseId})>(
      (ref, args) => ref
          .watch(caseProgressRepositoryProvider)
          .savedUpdates(args.lawyerId, args.caseId),
      retry: (_, _) => null,
    );

/// Lists the saved updates of a case, newest first.
class _SavedUpdatesSheet extends ConsumerWidget {
  const _SavedUpdatesSheet({
    required this.lawyerId,
    required this.caseId,
    required this.title,
  });
  final String lawyerId;
  final String caseId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ur = isUrduContext(context);
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(
      color: HaqPalette.of(context).mute,
    );
    final provider = _savedUpdatesProvider((
      lawyerId: lawyerId,
      caseId: caseId,
    ));
    final state = ref.watch(provider);
    final updates = state.value ?? const [];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        // A list that fits leaves the drag to the sheet, which it closes.
        primary: false,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Text(
            _pick(ur, 'Case updates', 'مقدمے کی اپڈیٹس'),
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(isolated(title)),
          const SizedBox(height: 8),
          if (state.isLoading)
            const LinearProgressIndicator()
          else if (state.hasError) ...[
            Text(
              _pick(
                ur,
                'Unable to load. Please try again.',
                'فہرست لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => ref.invalidate(provider),
              child: Text(AppLocalizations.of(context).retry),
            ),
          ] else if (updates.isEmpty)
            Text(_pick(ur, 'No updates yet.', 'ابھی کوئی اپڈیٹ نہیں۔')),
          for (final update in updates) ...[
            const Divider(height: 16),
            Text(caseDateLabel(update.postedAt, ur), style: muted),
            Text(isolatedLines(update.body)),
            if (update.visible)
              Text(
                _pick(ur, 'Visible to client', 'موکل کو دکھائی دے گی'),
                style: muted,
              ),
          ],
          if (updates.length == listedCaseUpdates) ...[
            const Divider(height: 16),
            Text(
              _pick(
                ur,
                'This list shows the newest $listedCaseUpdates updates.',
                'اس فہرست میں تازہ ترین $listedCaseUpdates اپڈیٹس ہیں۔',
              ),
              style: muted,
            ),
          ],
        ],
      ),
    );
  }
}
