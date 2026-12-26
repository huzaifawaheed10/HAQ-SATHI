import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/action_step.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/supabase_suspended_lawyers_repository.dart';
import '../domain/report_moderation.dart' show isValidResolutionReason;
import '../domain/suspended_lawyer.dart';
import 'verified_lawyers.dart';

String _pick(bool ur, String en, String urdu) => ur ? urdu : en;

final suspendedLawyersProvider =
    FutureProvider.autoDispose<List<SuspendedLawyer>>((ref) async {
      final admin = ref.watch(signedInUserProvider);
      if (admin == null) throw StateError('Session unavailable');
      return ref.read(suspendedLawyersRepositoryProvider).suspended(admin);
    }, retry: (_, _) => null);

/// The lawyers who are suspended now, each with the way back.
class SuspendedLawyers extends ConsumerWidget {
  const SuspendedLawyers({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    String own(String value) => ur ? isolated(value) : value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          _pick(ur, 'Suspended lawyers', 'معطل وکلا'),
          style: theme.textTheme.titleMedium,
        ),
        ...ref
            .watch(suspendedLawyersProvider)
            .when(
              skipLoadingOnRefresh: false,
              loading: () => const [LinearProgressIndicator()],
              error: (_, _) => [
                HaqActionNotice(
                  message: _pick(
                    ur,
                    'Suspended lawyers could not be loaded.',
                    'معطل وکلا لوڈ نہیں ہو سکے۔',
                  ),
                  actionLabel: text.retry,
                  onAction: () => ref.invalidate(suspendedLawyersProvider),
                ),
              ],
              data: (lawyers) => [
                if (lawyers.isEmpty)
                  EntryCard(
                    child: Text(
                      _pick(
                        ur,
                        'No lawyer is suspended.',
                        'کوئی وکیل معطل نہیں ہے۔',
                      ),
                    ),
                  ),
                for (final lawyer in lawyers)
                  EntryCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        Text(
                          _name(lawyer) ?? text.adminReviewUnnamed,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          '${text.applicationLicense}: ${own(lawyer.license)}',
                        ),
                        Text(
                          '${_pick(ur, 'Reason for the suspension', 'معطلی کی وجہ')}: ${own(lawyer.reason)}',
                        ),
                        OutlinedButton(
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => _ReinstateDialog(lawyer),
                          ),
                          child: Text(_pick(ur, 'Reinstate', 'بحال کریں')),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
      ],
    );
  }
}

String? _name(SuspendedLawyer lawyer) =>
    lawyer.name?.trim().isNotEmpty == true ? lawyer.name : null;

/// Asks for a reason, and says what coming back means. It closes with a
/// message only when the lawyer is no longer suspended.
class _ReinstateDialog extends ConsumerStatefulWidget {
  const _ReinstateDialog(this.lawyer);
  final SuspendedLawyer lawyer;

  @override
  ConsumerState<_ReinstateDialog> createState() => _ReinstateDialogState();
}

class _ReinstateDialogState extends ConsumerState<_ReinstateDialog> {
  final _reason = TextEditingController();
  bool _listed = false;
  bool _cannotBeListed = false;
  ActionStep _step = ActionStep.ready;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final admin = ref.read(signedInUserProvider);
    if (admin == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = ActionStep.sending;
      _cannotBeListed = false;
    });
    try {
      await ref
          .read(suspendedLawyersRepositoryProvider)
          .reinstate(
            admin,
            widget.lawyer.id,
            reason: _reason.text,
            listed: _listed,
          );
      if (mounted) _finish();
    } on ReinstateFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _cannotBeListed = failure.problem == ReinstateProblem.cannotBeListed;
        if (_cannotBeListed) _listed = false;
        _step = failure.problem == ReinstateProblem.unconfirmed
            ? ActionStep.unconfirmed
            : ActionStep.notDone;
      });
    }
  }

  /// After a try without an answer: whether the lawyer is still suspended.
  Future<void> _check() async {
    final admin = ref.read(signedInUserProvider);
    if (admin == null || !_step.mustCheck) return;
    setState(() => _step = ActionStep.checking);
    List<SuspendedLawyer>? now;
    try {
      now = await ref.read(suspendedLawyersRepositoryProvider).suspended(admin);
    } catch (_) {
      // No answer: another try stays blocked.
    }
    if (!mounted) return;
    if (now == null) {
      setState(() => _step = ActionStep.checkFailed);
    } else if (now.any((lawyer) => lawyer.id == widget.lawyer.id)) {
      setState(() => _step = ActionStep.checkedNotDone);
    } else {
      _finish();
    }
  }

  void _finish() {
    final ur = isUrduContext(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_pick(ur, 'Lawyer reinstated.', 'وکیل بحال کر دیا گیا۔')),
      ),
    );
    ref.invalidate(suspendedLawyersProvider);
    ref.invalidate(verifiedLawyersProvider);
    Navigator.pop(context);
  }

  String? _message(bool ur) => switch (_step) {
    _ when _cannotBeListed => _pick(
      ur,
      'Not done. This lawyer has not accepted the current consent text, so they can be reinstated but not listed.',
      'کارروائی نہیں ہوئی۔ اس وکیل نے موجودہ رضامندی قبول نہیں کی، اس لیے انہیں بحال کیا جا سکتا ہے مگر فہرست میں نہیں دکھایا جا سکتا۔',
    ),
    ActionStep.ready || ActionStep.sending || ActionStep.overtaken => null,
    ActionStep.notDone || ActionStep.checkedNotDone => _pick(
      ur,
      'Not done. The lawyer is still suspended. Try again.',
      'کارروائی نہیں ہوئی۔ وکیل ابھی معطل ہے۔ دوبارہ کوشش کریں۔',
    ),
    ActionStep.unconfirmed || ActionStep.checking => _pick(
      ur,
      'Could not confirm. The lawyer may be reinstated. Check before you try again.',
      'تصدیق نہیں ہو سکی۔ ممکن ہے وکیل بحال ہو چکا ہو۔ دوبارہ کوشش سے پہلے چیک کریں۔',
    ),
    ActionStep.checkFailed => _pick(
      ur,
      'Still could not confirm. Check your connection, then check again.',
      'اب بھی تصدیق نہیں ہو سکی۔ کنکشن دیکھیں، پھر دوبارہ چیک کریں۔',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final name = switch (_name(widget.lawyer)) {
      final name? => isolated(name),
      null => AppLocalizations.of(context).adminReviewUnnamed,
    };
    final checks = _step.mustCheck || _step == ActionStep.checking;
    return UnsavedEntries(
      hasEntries: () => _step.isOpen && _reason.text.trim().isNotEmpty,
      busy: _step.isWaiting,
      child: AlertDialog(
        scrollable: true,
        title: Text(_pick(ur, 'Reinstate $name?', '$name کو بحال کریں؟')),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Text(
              _pick(
                ur,
                'They can open their cases and take requests again. Cancelled requests do not come back, and phone sharing stays off.',
                'وکیل دوبارہ اپنے مقدمات کھول سکیں گے اور درخواستیں لے سکیں گے۔ منسوخ شدہ درخواستیں واپس نہیں آئیں گی، اور فون نمبر کی شیئرنگ بند رہے گی۔',
              ),
            ),
            TextField(
              controller: _reason,
              readOnly: !_step.isOpen,
              maxLength: 1000,
              minLines: 2,
              maxLines: 4,
              enableIMEPersonalizedLearning: false,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: _pick(ur, 'Reason', 'وجہ'),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                _pick(
                  ur,
                  'Show in Find a lawyer again',
                  '"وکیل تلاش کریں" میں دوبارہ دکھائیں',
                ),
              ),
              value: _listed,
              onChanged: _step.isOpen
                  ? (value) => setState(() => _listed = value)
                  : null,
            ),
            if (_step.isWaiting) const LinearProgressIndicator(),
            if (_message(ur) case final message?)
              HaqActionNotice(
                message: message,
                actionLabel: checks
                    ? _pick(ur, 'Check again', 'دوبارہ چیک کریں')
                    : null,
                onAction: _step.mustCheck ? _check : null,
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _step.isWaiting ? null : () => LeaveScope.back(context),
            child: Text(_pick(ur, 'Cancel', 'منسوخ')),
          ),
          FilledButton(
            onPressed: _step.isOpen && isValidResolutionReason(_reason.text)
                ? _send
                : null,
            child: Text(_pick(ur, 'Reinstate', 'بحال کریں')),
          ),
        ],
      ),
    );
  }
}
