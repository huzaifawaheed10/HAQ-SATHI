import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/action_step.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/report_moderation_repository.dart';
import '../domain/report_moderation.dart';
import 'admin_activity_list.dart';

final adminReportsProvider = FutureProvider.autoDispose<List<ModerationReport>>(
  (ref) async {
    final admin = ref.watch(signedInUserProvider);
    if (admin == null) throw StateError('Session unavailable');
    return ref.read(reportModerationRepositoryProvider).reports(admin);
  },
  // Failures show their state at once; no automatic background retries.
  retry: (_, _) => null,
);

/// S13 Reports & Content: review open reports, then suspend or dismiss with a reason.
class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final reports = ref.watch(adminReportsProvider);
    final title = ur ? 'رپورٹس اور مواد' : 'Reports & Content';

    final Widget body = reports.when(
      // Try again and the reload after an action show that they are working.
      skipLoadingOnRefresh: false,
      loading: () => const LinearProgressIndicator(),
      error: (_, _) {
        return HaqEmptyState(
          icon: Icons.error_outline,
          title: ur ? 'رپورٹس لوڈ نہیں ہو سکیں' : 'Reports could not be loaded',
          body: ur ? 'دوبارہ کوشش کریں۔' : 'Try again.',
          actionLabel: AppLocalizations.of(context).retry,
          onAction: () => ref.invalidate(adminReportsProvider),
        );
      },
      data: (items) => items.isEmpty
          ? HaqEmptyState(
              icon: Icons.inbox_outlined,
              title: ur ? 'کوئی رپورٹ نہیں' : 'No reports',
              body: ur
                  ? 'ابھی کوئی رپورٹ جمع نہیں ہوئی۔'
                  : 'No reports have been submitted.',
            )
          : _ReportSections(items: items, ur: ur),
    );

    return EntryPage(
      title: title,
      compactHeader: true,
      brandedAppBar: true,
      // The design shows no arrow here; the link below also leads back.
      showBackButton: false,
      header: EntryScreenHeader.neutral(title: title, pill: null),
      children: [
        body,
        const SizedBox(height: 16),
        Text(
          ur ? 'حالیہ سرگرمی' : 'Recent activity',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const AdminActivityList(),
        const SizedBox(height: 16),
        _NotConnectedCard(
          label: ur ? 'مضمون کے خلاصے کا جائزہ' : 'Article summary audit',
        ),
        const SizedBox(height: 12),
        _NotConnectedCard(label: ur ? 'ہیلپ لائنز' : 'Helplines'),
        const SizedBox(height: 16),
        EntryCard(
          child: Row(
            children: [
              const Icon(Icons.history, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ur
                      ? 'ہر کارروائی سرور آڈٹ لاگ میں لکھی جاتی ہے۔'
                      : 'Every action is added to the audit log.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(adminOverviewPath),
          child: Text(ur ? 'ایڈمن اوورویو' : 'Admin Overview'),
        ),
      ],
    );
  }
}

/// A figure or item the design shows but no backend source exists for yet.
class _NotConnectedCard extends StatelessWidget {
  const _NotConnectedCard({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => EntryCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        const HaqNotConnectedNote(),
      ],
    ),
  );
}

class _ReportSections extends StatelessWidget {
  const _ReportSections({required this.items, required this.ur});
  final List<ModerationReport> items;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final open = items.where((r) => r.status == ReportStatus.open).toList();
    final closed = items.where((r) => r.status != ReportStatus.open).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          ur ? '${open.length} کھلی رپورٹس' : '${open.length} open',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (open.isEmpty)
          EntryCard(
            child: Text(ur ? 'کوئی کھلی رپورٹ نہیں۔' : 'No open reports.'),
          ),
        for (final report in open) ...[
          _ReportTile(report: report, ur: ur),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        Text(
          ur ? 'بند رپورٹس' : 'Closed reports',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (closed.isEmpty)
          EntryCard(
            child: Text(
              ur ? 'ابھی کوئی بند رپورٹ نہیں۔' : 'No closed reports.',
            ),
          ),
        for (final report in closed) ...[
          _ReportTile(report: report, ur: ur),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// "Report: name", as the design titles a report card.
class _ReportHeading extends StatelessWidget {
  const _ReportHeading({required this.report, required this.ur});
  final ModerationReport report;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    final name =
        report.lawyerName ?? AppLocalizations.of(context).adminReviewUnnamed;
    return Text(
      ur ? 'رپورٹ: $name' : 'Report: $name',
      style: Theme.of(context).textTheme.titleMedium,
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report, required this.ur});
  final ModerationReport report;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        // A drag closes a sheet without asking, and the reason would be lost.
        enableDrag: false,
        builder: (_) => _ReportSheet(report: report, ur: ur),
      ),
      child: EntryCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ReportHeading(report: report, ur: ur),
                ),
                const SizedBox(width: 8),
                _StatusChip(status: report.status, ur: ur),
              ],
            ),
            const SizedBox(height: 4),
            Text(report.reason),
            const SizedBox(height: 4),
            Text(
              DateFormat.yMMMd(Localizations.localeOf(context).toString())
                  .format(report.reportedAt.toLocal()),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.ur});
  final ReportStatus status;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    final palette = HaqPalette.of(context);
    final (label, color) = switch (status) {
      ReportStatus.open => (ur ? 'کھلی' : 'Open', palette.open),
      ReportStatus.actionTaken => (
        ur ? 'کارروائی ہوئی' : 'Action taken',
        HaqPalette.urgentRed,
      ),
      ReportStatus.dismissed => (ur ? 'خارج' : 'Dismissed', palette.closed),
    };
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Reason and actions for one report. Both actions stay disabled until the
/// reason is valid, and closed reports show no actions. The sheet closes with
/// a success message only when the server has confirmed the action.
class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({required this.report, required this.ur});
  final ModerationReport report;
  final bool ur;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  final _reason = TextEditingController();
  ActionStep _step = ActionStep.ready;

  /// The action last sent, which a check after an unconfirmed one looks for.
  ReportDecision _sent = ReportDecision.dismiss;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool get _open =>
      widget.report.status == ReportStatus.open &&
      _step != ActionStep.overtaken;
  bool get _canAct => _step.isOpen && isValidResolutionReason(_reason.text);

  Future<void> _act(ReportDecision decision) async {
    // A closing dialog gives focus back to the last text field, which would
    // bring the keyboard back over the answer.
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(
        report: widget.report,
        decision: decision,
        ur: widget.ur,
      ),
    );
    if (confirmed == true && mounted) await _send(decision);
  }

  Future<void> _send(ReportDecision decision) async {
    final auth = ref.read(authenticationControllerProvider);
    if (auth is! AuthenticationAuthenticated) {
      setState(() => _step = ActionStep.notDone);
      return;
    }
    setState(() {
      _sent = decision;
      _step = ActionStep.sending;
    });
    try {
      await ref
          .read(reportModerationRepositoryProvider)
          .resolve(
            auth.identity.userId,
            widget.report,
            decision: decision,
            reason: _reason.text.trim(),
          );
      if (mounted) _finish();
    } catch (error) {
      if (!mounted) return;
      final problem = error is ReportActionFailure
          ? error.problem
          : ReportActionProblem.unconfirmed;
      switch (problem) {
        case ReportActionProblem.notDone:
          setState(() => _step = ActionStep.notDone);
        case ReportActionProblem.unconfirmed:
          setState(() => _step = ActionStep.unconfirmed);
        case ReportActionProblem.alreadyResolved:
          _showAlreadyResolved();
      }
    }
  }

  /// Reads the report after an unconfirmed action, before another try.
  Future<void> _check() async {
    final auth = ref.read(authenticationControllerProvider);
    if (!_step.mustCheck || auth is! AuthenticationAuthenticated) return;
    setState(() => _step = ActionStep.checking);
    ReportCheck? found;
    try {
      found = await ref
          .read(reportModerationRepositoryProvider)
          .check(
            auth.identity.userId,
            widget.report,
            decision: _sent,
            reason: _reason.text.trim(),
          );
    } catch (_) {
      // No answer: the actions stay blocked.
    }
    if (!mounted) return;
    switch (found) {
      case ReportCheck.done:
        _finish();
      case ReportCheck.stillOpen:
        setState(() => _step = ActionStep.checkedNotDone);
      case ReportCheck.resolvedOtherwise:
        _showAlreadyResolved();
      case null:
        setState(() => _step = ActionStep.checkFailed);
    }
  }

  /// The action is confirmed: say so, reload the list and close the sheet.
  void _finish() {
    final ur = widget.ur;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (_sent) {
          ReportDecision.dismiss =>
            ur ? 'رپورٹ خارج کر دی گئی۔' : 'Report dismissed.',
          ReportDecision.suspend when widget.report.lawyerSuspended =>
            ur ? 'رپورٹ بند کر دی گئی۔' : 'Report closed.',
          ReportDecision.suspend =>
            ur
                ? 'وکیل معطل کر دیا گیا اور رپورٹ بند ہو گئی۔'
                : 'Lawyer suspended and report closed.',
        }),
      ),
    );
    _reload();
    Navigator.of(context).pop();
  }

  void _showAlreadyResolved() {
    _reload();
    setState(() => _step = ActionStep.overtaken);
  }

  void _reload() {
    ref.invalidate(adminReportsProvider);
    // Each action also adds a row to the activity list on this screen.
    ref.invalidate(recentActivityProvider);
  }

  Widget? _notice() {
    final ur = widget.ur;
    final message = switch (_step) {
      ActionStep.ready || ActionStep.sending => null,
      ActionStep.notDone =>
        ur
            ? 'کارروائی نہیں ہوئی۔ کچھ تبدیل نہیں ہوا اور آپ کی وجہ موجود ہے۔ دوبارہ کوشش کریں۔'
            : 'Not done. Nothing was changed, and your reason is kept. Try again.',
      ActionStep.unconfirmed || ActionStep.checking =>
        ur
            ? 'تصدیق نہیں ہو سکی۔ ممکن ہے کارروائی ہو چکی ہو۔ دوبارہ کوشش سے پہلے رپورٹ چیک کریں۔'
            : 'Could not confirm. The action may have gone through. Check the report before you try again.',
      ActionStep.checkFailed =>
        ur
            ? 'اب بھی تصدیق نہیں ہو سکی۔ کنکشن دیکھیں، پھر رپورٹ دوبارہ چیک کریں۔'
            : 'Still could not confirm. Check your connection, then check the report again.',
      ActionStep.checkedNotDone =>
        ur
            ? 'کارروائی نہیں ہوئی۔ رپورٹ ابھی کھلی ہے، اس لیے آپ دوبارہ کوشش کر سکتے ہیں۔'
            : 'Not done. The report is still open, so you can try again.',
      ActionStep.overtaken =>
        ur
            ? 'کارروائی نہیں ہوئی۔ یہ رپورٹ پہلے ہی نمٹائی جا چکی ہے یا اب دستیاب نہیں۔'
            : 'Not done. This report was already resolved or is no longer available.',
    };
    if (message == null) return null;
    final canCheck = _step.mustCheck || _step == ActionStep.checking;
    return HaqActionNotice(
      message: message,
      actionLabel: canCheck ? (ur ? 'رپورٹ چیک کریں' : 'Check report') : null,
      onAction: _step.mustCheck ? _check : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ur = widget.ur;
    final theme = Theme.of(context);
    final report = widget.report;
    final tooLong =
        _reason.text.trim().runes.length > reportResolutionReasonMaxLength;
    return PopScope<Object?>(
      onPopInvokedWithResult: (didPop, _) {
        // Leaving without a check: the reloaded list shows the real state.
        if (didPop && _step.mustCheck) _reload();
      },
      child: UnsavedEntries(
        hasEntries: () =>
            _open && _step.isOpen && _reason.text.trim().isNotEmpty,
        busy: _step.isWaiting,
        child: SafeArea(
          child: SingleChildScrollView(
            // Room for the keyboard, so the actions can be scrolled above it.
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _ReportHeading(report: report, ur: ur),
                const SizedBox(height: 8),
                Text(ur ? 'وجہ' : 'Reason', style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(report.reason),
                if (report.details case final details?) ...[
                  const SizedBox(height: 8),
                  Text(
                    ur ? 'تفصیل' : 'Details',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(isolatedLines(details)),
                ],
                const SizedBox(height: 16),
                if (_open)
                  TextField(
                    enableIMEPersonalizedLearning: false,
                    controller: _reason,
                    enabled: _step.isOpen,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: reportResolutionReasonMaxLength,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: ur
                          ? 'اس کارروائی کی وجہ'
                          : 'Reason for this action',
                      errorText: tooLong
                          ? (ur
                                ? 'وجہ $reportResolutionReasonMaxLength حروف کے اندر رکھیں۔'
                                : 'Keep the reason within $reportResolutionReasonMaxLength characters.')
                          : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                if (_step.isWaiting) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ],
                if (_notice() case final notice?) ...[
                  const SizedBox(height: 8),
                  notice,
                ],
                if (_open) ...[
                  const SizedBox(height: 8),
                  FilledButton(
                    style: _suspendStyle,
                    onPressed: _canAct
                        ? () => _act(ReportDecision.suspend)
                        : null,
                    child: Text(ur ? 'وکیل معطل کریں' : 'Suspend Lawyer'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _canAct
                        ? () => _act(ReportDecision.dismiss)
                        : null,
                    child: Text(ur ? 'خارج کریں' : 'Dismiss'),
                  ),
                ] else if (_step == ActionStep.overtaken) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      ur ? 'رپورٹس پر واپس جائیں' : 'Back to reports',
                    ),
                  ),
                ] else
                  Text(
                    ur ? 'یہ رپورٹ بند ہو چکی ہے۔' : 'This report is closed.',
                  ),
                const SizedBox(height: 12),
                Text(
                  ur
                      ? 'ہر کارروائی آڈٹ لاگ میں شامل ہوتی ہے۔'
                      : 'Every action is added to the audit log.',
                  style: theme.textTheme.bodySmall,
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
      ),
    );
  }
}

/// The design's red suspend button. White text in both themes.
final _suspendStyle = FilledButton.styleFrom(
  backgroundColor: HaqPalette.urgentRed,
  foregroundColor: Colors.white,
);

/// Asks before an action. For a suspension it names the lawyer and lists what
/// the server does; for a lawyer who is already suspended, the server only
/// closes the report.
class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({
    required this.report,
    required this.decision,
    required this.ur,
  });
  final ModerationReport report;
  final ReportDecision decision;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    final name = report.lawyerName;
    final shownName = name ?? AppLocalizations.of(context).adminReviewUnnamed;
    final suspend = decision == ReportDecision.suspend;
    final (title, lines, confirm) = switch (decision) {
      ReportDecision.dismiss => (
        ur ? 'یہ رپورٹ خارج کریں؟' : 'Dismiss this report?',
        [
          ur
              ? 'یہ رپورٹ بند ہو جائے گی۔'
              : 'This report will be closed without action.',
        ],
        ur ? 'خارج کریں' : 'Dismiss',
      ),
      ReportDecision.suspend when report.lawyerSuspended => (
        ur ? 'یہ رپورٹ بند کریں؟' : 'Close this report?',
        [
          ur
              ? '$shownName پہلے سے معطل ہیں، اس لیے وکیل کے لیے کچھ نہیں بدلے گا۔'
              : '$shownName is already suspended, so nothing changes for the lawyer.',
          ur
              ? 'یہ رپورٹ "کارروائی ہوئی" کے طور پر بند ہو جائے گی۔'
              : 'This report is closed as "Action taken".',
        ],
        ur ? 'رپورٹ بند کریں' : 'Close report',
      ),
      ReportDecision.suspend => (
        name == null
            ? (ur ? 'وکیل معطل کریں؟' : 'Suspend this lawyer?')
            : (ur ? '$name کو معطل کریں؟' : 'Suspend $name?'),
        [
          if (name == null)
            ur
                ? 'اس وکیل نے نام نہیں دیا۔'
                : 'This lawyer has not given a name.',
          ur
              ? '• وکیل کو "وکیل تلاش کریں" کی فہرست سے ہٹا دیا جائے گا۔'
              : '• The lawyer is removed from Find a lawyer.',
          ur
              ? '• وکیل اپنے مقدمات نہیں کھول سکیں گے اور درخواستیں نہیں لے سکیں گے۔'
              : '• They can no longer open their cases or take requests.',
          ur
              ? '• جن درخواستوں کا جواب نہیں دیا گیا وہ منسوخ ہو جائیں گی، اور یہ ان شہریوں کی ہسٹری میں نظر آئے گا۔'
              : '• Requests they have not answered are cancelled, and those citizens see this in their History.',
          ur
              ? '• آپ کی وجہ وکیل کے ریکارڈ میں محفوظ ہوگی، اور وکیل کا اکاؤنٹ اسے پڑھ سکتا ہے۔'
              : '• Your reason is saved on the lawyer\'s record, and the lawyer\'s account can read it.',
          ur
              ? '• یہ رپورٹ "کارروائی ہوئی" کے طور پر بند ہو جائے گی۔'
              : '• This report is closed as "Action taken".',
          ur
              ? '• وکیل کے ساتھ فون نمبر کی شیئرنگ بند ہو جائے گی، اور بحالی کے بعد بھی بند رہے گی۔'
              : '• Phone sharing with them ends, and stays off if they come back.',
          ur
              ? '• صرف ایڈمن وکیل کو بحال کر سکتا ہے، لائسنس کے جائزے کی اسکرین پر۔'
              : '• Only an admin can reinstate the lawyer, on the licence review screen.',
        ],
        ur ? 'وکیل معطل کریں' : 'Suspend Lawyer',
      ),
    };
    return AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [for (final line in lines) Text(line)],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(ur ? 'منسوخ' : 'Cancel'),
        ),
        FilledButton(
          style: suspend ? _suspendStyle : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    );
  }
}
