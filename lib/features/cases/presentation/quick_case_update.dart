import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/action_step.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/case_progress_repository.dart';
import '../domain/case_progress.dart';
import 'case_actions.dart';

String _pick(bool ur, String en, String urdu) => ur ? urdu : en;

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

/// A case that can take an update.
typedef OpenCase = ({String id, String title, CaseSharing sharing});

/// Writes an update to one of the open [cases]. It says that the update is
/// saved only when the server has confirmed it, and starts with the last one
/// while that is unconfirmed.
class QuickCaseUpdate extends ConsumerStatefulWidget {
  const QuickCaseUpdate({
    super.key,
    required this.lawyerId,
    required this.cases,
    required this.onChanged,
  });
  final String lawyerId;
  final List<OpenCase> cases;
  final VoidCallback onChanged;

  @override
  ConsumerState<QuickCaseUpdate> createState() => _QuickCaseUpdateState();
}

class _QuickCaseUpdateState extends ConsumerState<QuickCaseUpdate>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _text;
  ActionStep _step = ActionStep.ready;

  /// The update last sent, which a check looks for.
  CaseUpdate? _sent;
  String? _caseId;

  /// The client of a shared case is told, unless the lawyer says otherwise.
  bool _notify = true;

  /// What is half written stays while the page is scrolled.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _sent = ref.read(unconfirmedCaseUpdatesProvider).values.firstOrNull;
    if (_sent case final sent?) {
      _step = ActionStep.unconfirmed;
      _caseId = sent.caseId;
      _notify = sent.visible;
    }
    _text = TextEditingController(text: _sent?.body);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// The chosen case, or the first one. Null when none is open any more.
  OpenCase? get _case =>
      widget.cases.where((item) => item.id == _caseId).firstOrNull ??
      (_step.isOpen ? widget.cases.firstOrNull : null);

  bool get _canPost =>
      _step.isOpen && _case != null && isValidCaseUpdate(_text.text);

  Future<void> _post() async {
    final chosen = _case;
    if (!_canPost || chosen == null) return;
    // Puts the keyboard away, so that the answer can be seen.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = ActionStep.sending;
      _caseId = chosen.id;
    });
    final repository = ref.read(caseProgressRepositoryProvider);
    final unconfirmed = ref.read(unconfirmedCaseUpdatesProvider.notifier);
    final CaseUpdate update;
    try {
      update = await repository.prepareUpdate(
        widget.lawyerId,
        chosen.id,
        _text.text,
        visible: _notify && chosen.sharing == CaseSharing.shared,
      );
    } catch (_) {
      // Nothing was sent.
      if (mounted) setState(() => _step = ActionStep.notDone);
      return;
    }
    if (!mounted) return;
    _sent = update;
    // Kept until the server has answered, however this screen is left.
    unconfirmed.add(widget.lawyerId, update);
    try {
      await repository.postUpdate(widget.lawyerId, update);
      unconfirmed.remove(update.caseId);
      if (mounted) _finish();
    } catch (error) {
      final step = stepAfterCaseAction(error);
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

  /// Ready for the next update.
  void _startAgain() {
    _text.clear();
    setState(() {
      _step = ActionStep.ready;
      _sent = null;
      _caseId = null;
      _notify = true;
    });
  }

  void _finish() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _pick(isUrduContext(context), 'Update saved.', 'اپڈیٹ محفوظ ہو گئی۔'),
        ),
      ),
    );
    _startAgain();
    widget.onChanged();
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
    ActionStep.checkFailed => caseCheckFailedText(ur),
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
    super.build(context);
    final chosen = _case;
    if (chosen == null && _step == ActionStep.ready) {
      return const SizedBox.shrink();
    }
    final ur = isUrduContext(context);
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final shared = chosen?.sharing == CaseSharing.shared;
    final visible = shared && _notify;
    final tooLong = _text.text.trim().runes.length > caseUpdateMaxLength;
    return UnsavedEntries(
      // A text that was sent is kept until the server has answered.
      hasEntries: () => _step.isOpen && _text.text.trim().isNotEmpty,
      busy: _step.isWaiting,
      child: EntryCard(
        title: text.caseUpdateTitle,
        plain: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            if (chosen != null && widget.cases.length > 1)
              DropdownButtonFormField<String>(
                key: ValueKey(chosen.id),
                initialValue: chosen.id,
                isExpanded: true,
                style: texts.bodyMedium,
                decoration: InputDecoration(labelText: text.caseUpdateFor),
                items: [
                  for (final item in widget.cases)
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(
                        isolated(item.title),
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                      ),
                    ),
                ],
                onChanged: _step.isOpen
                    ? (id) => setState(() => _caseId = id)
                    : null,
              ),
            Semantics(
              label: text.caseUpdateTitle,
              child: TextField(
                enableIMEPersonalizedLearning: false,
                controller: _text,
                readOnly: !_step.isOpen,
                minLines: 1,
                maxLines: 5,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: text.caseUpdateHint,
                  hintMaxLines: 2,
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
            Row(
              children: [
                Expanded(
                  child: shared
                      ? _Tick(
                          text.caseUpdateNotify,
                          value: _notify,
                          onChanged: _step.isOpen
                              ? (value) => setState(() => _notify = value)
                              : null,
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 8),
                if (_step == ActionStep.overtaken)
                  OutlinedButton(
                    onPressed: _startAgain,
                    child: Text(
                      MaterialLocalizations.of(context).closeButtonLabel,
                    ),
                  )
                else
                  FilledButton(
                    onPressed: _canPost ? _post : null,
                    child: Text(_pick(ur, 'Post Update', 'اپڈیٹ شامل کریں')),
                  ),
              ],
            ),
            Text(
              visible
                  ? _pick(
                      ur,
                      'The client sees this update in their History. It cannot be taken back.',
                      'موکل یہ اپڈیٹ اپنی تاریخ میں دیکھے گا۔ یہ واپس نہیں لی جا سکتی۔',
                    )
                  : chosen?.sharing == CaseSharing.private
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
              style: texts.bodySmall!.copyWith(color: p.mute),
            ),
            if (_step.isWaiting) const LinearProgressIndicator(),
            if (_message(ur) case final message?)
              CaseNotice(message: message, step: _step, onCheck: _check),
          ],
        ),
      ),
    );
  }
}

/// A check mark with its words. All of it can be tapped.
class _Tick extends StatelessWidget {
  const _Tick(this.label, {required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final change = onChanged;
    return MergeSemantics(
      child: Semantics(
        checked: value,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: change == null ? null : () => change(!value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                spacing: 6,
                children: [
                  Icon(
                    value
                        ? Icons.check_box_outlined
                        : Icons.check_box_outline_blank_rounded,
                    size: 20,
                    color: value ? p.green : p.mute,
                  ),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall!.copyWith(
                        color: value ? p.green : p.mute,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
