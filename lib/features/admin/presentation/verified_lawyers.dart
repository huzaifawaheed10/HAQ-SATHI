import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/action_step.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/supabase_suspended_lawyers_repository.dart';
import '../data/supabase_verified_lawyers_repository.dart';
import '../domain/report_moderation.dart'
    show isValidResolutionReason, reportResolutionReasonMaxLength;
import '../domain/verified_lawyer.dart';
import 'admin_activity_list.dart';
import 'suspend_confirmation.dart';
import 'suspended_lawyers.dart';

String _pick(bool ur, String en, String urdu) => ur ? urdu : en;

final verifiedLawyersProvider =
    FutureProvider.autoDispose<List<VerifiedLawyer>>((ref) async {
      final admin = ref.watch(signedInUserProvider);
      if (admin == null) throw StateError('Session unavailable');
      return ref.read(verifiedLawyersRepositoryProvider).verified(admin);
    }, retry: (_, _) => null);

/// The lawyers whose licence is approved (FR-28), with search and Suspend.
class VerifiedLawyers extends ConsumerStatefulWidget {
  const VerifiedLawyers({super.key});

  @override
  ConsumerState<VerifiedLawyers> createState() => _VerifiedLawyersState();
}

class _VerifiedLawyersState extends ConsumerState<VerifiedLawyers> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final text = AppLocalizations.of(context);
    String own(String value) => ur ? isolated(value) : value;
    Widget say(String message) => EntryCard(child: Text(message));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          _pick(ur, 'Verified lawyers', 'تصدیق شدہ وکلا'),
          style: theme.textTheme.titleMedium,
        ),
        ...ref
            .watch(verifiedLawyersProvider)
            .when(
              skipLoadingOnRefresh: false,
              loading: () => const [LinearProgressIndicator()],
              error: (_, _) => [
                HaqActionNotice(
                  message: _pick(
                    ur,
                    'Verified lawyers could not be loaded.',
                    'تصدیق شدہ وکلا لوڈ نہیں ہو سکے۔',
                  ),
                  actionLabel: text.retry,
                  onAction: () => ref.invalidate(verifiedLawyersProvider),
                ),
              ],
              data: (lawyers) {
                if (lawyers.isEmpty) {
                  return [
                    say(
                      _pick(
                        ur,
                        'No lawyer is verified yet.',
                        'ابھی کوئی وکیل تصدیق شدہ نہیں۔',
                      ),
                    ),
                  ];
                }
                final found = [
                  for (final lawyer in lawyers)
                    if (lawyer.matches(_search.text)) lawyer,
                ];
                return [
                  TextField(
                    controller: _search,
                    enableIMEPersonalizedLearning: false,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      label: FieldLabel(
                        _pick(
                          ur,
                          'Search name, licence or city',
                          'نام، لائسنس یا شہر تلاش کریں',
                        ),
                      ),
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                  if (found.isEmpty)
                    say(
                      _pick(
                        ur,
                        'No verified lawyer matches.',
                        'کوئی تصدیق شدہ وکیل نہیں ملا۔',
                      ),
                    ),
                  for (final lawyer in found)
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
                          if (lawyer.city case final city?)
                            Text(own(cityLabel(city, urdu: ur))),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.colorScheme.error,
                              side: BorderSide(color: theme.colorScheme.error),
                            ),
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (_) => _SuspendDialog(lawyer),
                            ),
                            child: Text(_pick(ur, 'Suspend', 'معطل کریں')),
                          ),
                        ],
                      ),
                    ),
                ];
              },
            ),
      ],
    );
  }
}

String? _name(VerifiedLawyer lawyer) =>
    lawyer.name?.trim().isNotEmpty == true ? lawyer.name : null;

/// Asks for a reason, then asks as Reports does. It closes with a message only
/// when the lawyer is suspended.
class _SuspendDialog extends ConsumerStatefulWidget {
  const _SuspendDialog(this.lawyer);
  final VerifiedLawyer lawyer;

  @override
  ConsumerState<_SuspendDialog> createState() => _SuspendDialogState();
}

class _SuspendDialogState extends ConsumerState<_SuspendDialog> {
  final _reason = TextEditingController();
  ActionStep _step = ActionStep.ready;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final ur = isUrduContext(context);
    final name = _name(widget.lawyer);
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmActionDialog(
        title: suspensionTitle(name == null ? null : isolated(name), ur),
        lines: suspensionLines(name, ur, closesReport: false),
        confirm: _pick(ur, 'Suspend Lawyer', 'وکیل معطل کریں'),
        ur: ur,
        suspends: true,
      ),
    );
    if (confirmed == true && mounted) await _send();
  }

  Future<void> _send() async {
    final admin = ref.read(signedInUserProvider);
    if (admin == null) return;
    setState(() => _step = ActionStep.sending);
    try {
      await ref
          .read(verifiedLawyersRepositoryProvider)
          .suspend(admin, widget.lawyer.id, reason: _reason.text);
      if (mounted) _finish();
    } on SuspendFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _step = failure.problem == SuspendProblem.unconfirmed
            ? ActionStep.unconfirmed
            : ActionStep.notDone,
      );
      // A refusal can mean that the list behind the dialog is out of date.
      if (_step == ActionStep.notDone) _reload();
    }
  }

  /// After a try without an answer: whether the lawyer is suspended now.
  Future<void> _check() async {
    final admin = ref.read(signedInUserProvider);
    if (admin == null || !_step.mustCheck) return;
    setState(() => _step = ActionStep.checking);
    bool? suspended;
    try {
      final now = await ref
          .read(suspendedLawyersRepositoryProvider)
          .suspended(admin);
      suspended = now.any((lawyer) => lawyer.id == widget.lawyer.id);
    } catch (_) {
      // No answer: another try stays blocked.
    }
    if (!mounted) return;
    switch (suspended) {
      case true:
        _finish();
      case false:
        setState(() => _step = ActionStep.checkedNotDone);
      case null:
        setState(() => _step = ActionStep.checkFailed);
    }
  }

  void _reload() {
    ref.invalidate(verifiedLawyersProvider);
    ref.invalidate(suspendedLawyersProvider);
    // A suspension also adds a row to the activity list.
    ref.invalidate(recentActivityProvider);
  }

  void _finish() {
    final ur = isUrduContext(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_pick(ur, 'Lawyer suspended.', 'وکیل معطل کر دیا گیا۔')),
      ),
    );
    _reload();
    Navigator.pop(context);
  }

  String? _message(bool ur) => switch (_step) {
    ActionStep.ready || ActionStep.sending || ActionStep.overtaken => null,
    ActionStep.notDone || ActionStep.checkedNotDone => _pick(
      ur,
      'Not done. The lawyer is not suspended. Try again.',
      'کارروائی نہیں ہوئی۔ وکیل معطل نہیں ہوا۔ دوبارہ کوشش کریں۔',
    ),
    ActionStep.unconfirmed || ActionStep.checking => _pick(
      ur,
      'Could not confirm. The lawyer may be suspended. Check before you try again.',
      'تصدیق نہیں ہو سکی۔ ممکن ہے وکیل معطل ہو چکا ہو۔ دوبارہ کوشش سے پہلے چیک کریں۔',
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
        title: Text(name),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            TextField(
              controller: _reason,
              readOnly: !_step.isOpen,
              maxLength: reportResolutionReasonMaxLength,
              minLines: 2,
              maxLines: 4,
              enableIMEPersonalizedLearning: false,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                label: FieldLabel(
                  _pick(ur, 'Reason for this action', 'اس کارروائی کی وجہ'),
                ),
              ),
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
            style: suspendStyle,
            onPressed: _step.isOpen && isValidResolutionReason(_reason.text)
                ? _ask
                : null,
            child: Text(_pick(ur, 'Suspend Lawyer', 'وکیل معطل کریں')),
          ),
        ],
      ),
    );
  }
}
