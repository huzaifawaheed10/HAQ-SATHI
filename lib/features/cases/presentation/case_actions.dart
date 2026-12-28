import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/action_step.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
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

/// Who can follow the case, or null for one that was never shared.
String? caseSharingNote(CaseSharing sharing, bool ur) => switch (sharing) {
  CaseSharing.private => null,
  CaseSharing.shared => _pick(
    ur,
    'Shared with the client.',
    'موکل کے ساتھ شیئر ہے۔',
  ),
  CaseSharing.stopped => _pick(
    ur,
    'Sharing was stopped. The client keeps what was shared before.',
    'شیئرنگ روک دی گئی ہے۔ جو پہلے شیئر ہوا وہ موکل کے پاس رہتا ہے۔',
  ),
};

String markPaidLabel(bool ur) => _pick(ur, 'Mark Paid', 'ادائیگی درج کریں');

/// A date and time on a case. In Urdu, the isolate keeps the English date in
/// one piece; without it the day is drawn on the other side of the month.
String caseDateLabel(DateTime value, bool ur) {
  final date = DateFormat('d MMM yyyy, h:mm a').format(value.toLocal());
  return ur ? isolated(date) : date;
}

final unconfirmedCaseUpdatesProvider =
    NotifierProvider<UnconfirmedCaseUpdates, Map<String, CaseUpdate>>(
      UnconfirmedCaseUpdates.new,
    );

/// Updates that were sent and not confirmed, by case id. They outlive the
/// sheet and the screen, so that leaving does not skip the check.
final class UnconfirmedCaseUpdates extends Notifier<Map<String, CaseUpdate>> {
  /// Whose updates these are.
  String? _lawyerId;

  @override
  Map<String, CaseUpdate> build() {
    ref.listen(authenticationControllerProvider, (_, auth) {
      final ended = switch (auth) {
        AuthenticationUnauthenticated() => true,
        AuthenticationAuthenticated(:final identity) =>
          identity.userId != _lawyerId,
        // A weak connection can interrupt the session for a moment. That is
        // also when an update goes unconfirmed, so they are kept.
        _ => false,
      };
      if (ended) state = const {};
    });
    return const {};
  }

  void add(String lawyerId, CaseUpdate update) {
    _lawyerId = lawyerId;
    state = {...state, update.caseId: update};
  }

  void remove(String caseId) => state = {...state}..remove(caseId);
}

/// The fee of a case, and what a lawyer can do on its card: move it to the
/// next stage, add an update, read the saved ones, mark the fee as paid and
/// stop sharing it. [onChanged] runs when the list of cases may no longer show what the
/// server holds.
class CaseActions extends ConsumerWidget {
  const CaseActions({
    super.key,
    required this.lawyerId,
    required this.caseId,
    required this.title,
    required this.stage,
    required this.feePaisa,
    required this.feeStatus,
    required this.sharing,
    required this.onChanged,
  });

  final String lawyerId;
  final String caseId;
  final String title;
  final CaseStage stage;
  final CaseSharing sharing;
  final int feePaisa;

  /// Null when the app does not know the status; the fee is then left out.
  final FeeStatus? feeStatus;
  final VoidCallback onChanged;

  void _askToMove(BuildContext context, WidgetRef ref, CaseStage next) {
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
          ActionStep.checkFailed => _checkFailedText(ur),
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

  void _askToStopSharing(BuildContext context, WidgetRef ref) {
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
          ActionStep.checkFailed => _checkFailedText(ur),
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

  void _writeUpdate(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // A drag closes a sheet without asking, and the text would be lost.
      enableDrag: false,
      builder: (_) => _CaseUpdateSheet(
        lawyerId: lawyerId,
        caseId: caseId,
        title: title,
        sharing: sharing,
        onChanged: onChanged,
      ),
    );
  }

  void _showUpdates(BuildContext context) {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ur = isUrduContext(context);
    final next = stage.next;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (feeStatus case final status?)
          _FeeLine(paisa: feePaisa, status: status),
        if (next == null)
          Text(
            _pick(
              ur,
              'This case is closed, so no more updates can be added.',
              'یہ مقدمہ بند ہے، اس لیے مزید اپڈیٹ شامل نہیں کی جا سکتی۔',
            ),
          ),
        Wrap(
          spacing: 8,
          children: [
            if (next != null) ...[
              FilledButton.tonal(
                onPressed: () => _askToMove(context, ref, next),
                child: Text(
                  _pick(
                    ur,
                    'Move to next stage: ${caseStageLabel(next, ur)}',
                    'اگلے مرحلے میں لے جائیں: ${caseStageLabel(next, ur)}',
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: () => _writeUpdate(context),
                child: Text(_pick(ur, 'Quick case update', 'فوری مقدمہ اپڈیٹ')),
              ),
            ],
            OutlinedButton(
              onPressed: () => _showUpdates(context),
              child: Text(_pick(ur, 'View updates', 'اپڈیٹس دیکھیں')),
            ),
            if (feeStatus == FeeStatus.unpaid)
              OutlinedButton(
                onPressed: () => showMarkPaidDialog(
                  context,
                  ref,
                  lawyerId: lawyerId,
                  caseId: caseId,
                  title: title,
                  feePaisa: feePaisa,
                  onChanged: onChanged,
                ),
                child: Text(markPaidLabel(ur)),
              ),
            if (sharing == CaseSharing.shared)
              OutlinedButton(
                onPressed: () => _askToStopSharing(context, ref),
                child: Text(_pick(ur, 'Stop sharing', 'شیئرنگ روکیں')),
              ),
          ],
        ),
      ],
    );
  }
}

class _FeeLine extends StatelessWidget {
  const _FeeLine({required this.paisa, required this.status});
  final int paisa;
  final FeeStatus status;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    return Text.rich(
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
        ActionStep.checkFailed => _checkFailedText(ur),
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
ActionStep _stepAfter(Object error) => switch (error) {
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
class _CaseNotice extends StatelessWidget {
  const _CaseNotice({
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

String _checkFailedText(bool ur) => _pick(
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
      if (mounted) _stop(_stepAfter(error));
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
            _CaseNotice(message: message, step: _step, onCheck: _check),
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

/// Writes one update. It closes with a success message only when the server
/// has confirmed it, and opens with the last one while that is unconfirmed.
class _CaseUpdateSheet extends ConsumerStatefulWidget {
  const _CaseUpdateSheet({
    required this.lawyerId,
    required this.caseId,
    required this.title,
    required this.sharing,
    required this.onChanged,
  });
  final String lawyerId;
  final String caseId;
  final String title;
  final CaseSharing sharing;
  final VoidCallback onChanged;

  @override
  ConsumerState<_CaseUpdateSheet> createState() => _CaseUpdateSheetState();
}

class _CaseUpdateSheetState extends ConsumerState<_CaseUpdateSheet> {
  late final TextEditingController _text;
  ActionStep _step = ActionStep.ready;

  /// The update last sent, which a check looks for.
  CaseUpdate? _sent;

  /// Off at first, so that nothing reaches the client by mistake.
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _sent = ref.read(unconfirmedCaseUpdatesProvider)[widget.caseId];
    if (_sent != null) _step = ActionStep.unconfirmed;
    _visible = _sent?.visible ?? false;
    _text = TextEditingController(text: _sent?.body);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _canPost => _step.isOpen && isValidCaseUpdate(_text.text);

  Future<void> _post() async {
    if (!_canPost) return;
    // Puts the keyboard away, so that the answer can be seen.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = ActionStep.sending);
    final repository = ref.read(caseProgressRepositoryProvider);
    final unconfirmed = ref.read(unconfirmedCaseUpdatesProvider.notifier);
    final CaseUpdate update;
    try {
      update = await repository.prepareUpdate(
        widget.lawyerId,
        widget.caseId,
        _text.text,
        visible: _visible,
      );
    } catch (_) {
      // Nothing was sent.
      if (mounted) setState(() => _step = ActionStep.notDone);
      return;
    }
    if (!mounted) return;
    _sent = update;
    // Kept until the server has answered, however this sheet is left.
    unconfirmed.add(widget.lawyerId, update);
    try {
      await repository.postUpdate(widget.lawyerId, update);
      unconfirmed.remove(update.caseId);
      if (mounted) _finish();
    } catch (error) {
      final step = _stepAfter(error);
      _blocked =
          error is CaseActionFailure &&
          error.problem == CaseActionProblem.blocked;
      if (step != ActionStep.unconfirmed) unconfirmed.remove(update.caseId);
      if (!mounted) return;
      setState(() => _step = step);
      if (step == ActionStep.overtaken) widget.onChanged();
    }
  }

  /// Looks for the update after an unconfirmed post, before another try.
  Future<void> _check() async {
    final update = _sent;
    if (update == null || !_step.mustCheck) return;
    setState(() => _step = ActionStep.checking);
    final unconfirmed = ref.read(unconfirmedCaseUpdatesProvider.notifier);
    bool? posted;
    try {
      posted = await ref
          .read(caseProgressRepositoryProvider)
          .isPosted(widget.lawyerId, update);
      unconfirmed.remove(update.caseId);
    } catch (_) {
      // No answer: posting stays blocked.
    }
    if (!mounted) return;
    switch (posted) {
      case true:
        _finish();
      case false:
        setState(() => _step = ActionStep.checkedNotDone);
      case null:
        setState(() => _step = ActionStep.checkFailed);
    }
  }

  void _finish() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _pick(isUrduContext(context), 'Update saved.', 'اپڈیٹ محفوظ ہو گئی۔'),
        ),
      ),
    );
    widget.onChanged();
    Navigator.pop(context);
  }

  /// Whether the last refusal was because of a block.
  bool _blocked = false;

  String? _message(bool ur) => switch (_step) {
    ActionStep.ready || ActionStep.sending => null,
    ActionStep.notDone when _blocked => AppLocalizations.of(
      context,
    ).refusedBlocked,
    ActionStep.notDone => _pick(
      ur,
      'Not done. The update was not saved, and your text is kept. Try again.',
      'کارروائی نہیں ہوئی۔ اپڈیٹ محفوظ نہیں ہوئی اور آپ کا متن موجود ہے۔ دوبارہ کوشش کریں۔',
    ),
    ActionStep.unconfirmed || ActionStep.checking => _pick(
      ur,
      'Could not confirm. The update may have been saved. Check the case before you post it again.',
      'تصدیق نہیں ہو سکی۔ ممکن ہے اپڈیٹ محفوظ ہو چکی ہو۔ دوبارہ شامل کرنے سے پہلے مقدمہ چیک کریں۔',
    ),
    ActionStep.checkFailed => _checkFailedText(ur),
    ActionStep.checkedNotDone => _pick(
      ur,
      'Not done. The update was not saved, so you can post it again.',
      'کارروائی نہیں ہوئی۔ اپڈیٹ محفوظ نہیں ہوئی، اس لیے آپ اسے دوبارہ شامل کر سکتے ہیں۔',
    ),
    ActionStep.overtaken => _pick(
      ur,
      'Not done. This case is closed now, so no update can be added.',
      'کارروائی نہیں ہوئی۔ یہ مقدمہ اب بند ہے، اس لیے اپڈیٹ شامل نہیں ہو سکتی۔',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final tooLong = _text.text.trim().runes.length > caseUpdateMaxLength;
    return UnsavedEntries(
      // A text that was sent is kept until the server has answered.
      hasEntries: () => _step.isOpen && _text.text.trim().isNotEmpty,
      busy: _step.isWaiting,
      child: SafeArea(
        child: SingleChildScrollView(
          // Room for the keyboard, so the button can be scrolled above it.
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Text(
                _pick(ur, 'Quick case update', 'فوری مقدمہ اپڈیٹ'),
                style: theme.textTheme.titleMedium,
              ),
              Text(isolated(widget.title)),
              if (widget.sharing == CaseSharing.shared)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _pick(ur, 'Visible to client', 'موکل کو دکھائی دے گی'),
                  ),
                  value: _visible,
                  onChanged: _step.isOpen
                      ? (value) => setState(() => _visible = value)
                      : null,
                ),
              Text(
                _visible
                    ? _pick(
                        ur,
                        'The client sees this update in their History. It cannot be taken back.',
                        'موکل یہ اپڈیٹ اپنی تاریخ میں دیکھے گا۔ یہ واپس نہیں لی جا سکتی۔',
                      )
                    : widget.sharing == CaseSharing.private
                    ? _pick(
                        ur,
                        'Only you can see this. The case is not shared with a client.',
                        'یہ صرف آپ دیکھ سکتے ہیں۔ یہ مقدمہ کسی موکل کے ساتھ شیئر نہیں ہے۔',
                      )
                    : _pick(
                        ur,
                        'Only you can see this update.',
                        'یہ اپڈیٹ صرف آپ دیکھ سکتے ہیں۔',
                      ),
                style: theme.textTheme.bodySmall,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextField(
                  enableIMEPersonalizedLearning: false,
                  controller: _text,
                  readOnly: !_step.isOpen,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: caseUpdateMaxLength,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: _pick(ur, 'Update', 'اپڈیٹ'),
                    errorText: tooLong
                        ? _pick(
                            ur,
                            'Keep the update within $caseUpdateMaxLength characters.',
                            'اپڈیٹ $caseUpdateMaxLength حروف کے اندر رکھیں۔',
                          )
                        : null,
                  ),
                ),
              ),
              if (_step.isWaiting) const LinearProgressIndicator(),
              if (_message(ur) case final message?)
                _CaseNotice(message: message, step: _step, onCheck: _check),
              if (_step == ActionStep.overtaken)
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(_backToCases(ur)),
                )
              else
                FilledButton(
                  onPressed: _canPost ? _post : null,
                  child: Text(_pick(ur, 'Post Update', 'اپڈیٹ شامل کریں')),
                ),
              if (_step != ActionStep.overtaken)
                TextButton(
                  onPressed: _step.isWaiting
                      ? null
                      : () => LeaveScope.back(context),
                  child: Text(
                    MaterialLocalizations.of(context).closeButtonLabel,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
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
