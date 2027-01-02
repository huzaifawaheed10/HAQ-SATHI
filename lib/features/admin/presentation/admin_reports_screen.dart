import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/action_step.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/mid_dot.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../../rights/domain/article_review.dart';
import '../data/report_moderation_repository.dart';
import '../data/supabase_admin_activity_repository.dart';
import '../domain/admin_activity.dart';
import '../domain/report_moderation.dart';
import 'suspend_confirmation.dart';
import 'admin_activity_list.dart';
import 'admin_content_screen.dart';
import 'admin_overview_screen.dart' show overviewCountsProvider;
import 'admin_page.dart';
import 'citizen_reports_section.dart';

final adminReportsProvider = FutureProvider.autoDispose<List<ModerationReport>>(
  (ref) async {
    final admin = ref.watch(signedInUserProvider);
    if (admin == null) throw StateError('Session unavailable');
    return ref.read(reportModerationRepositoryProvider).reports(admin);
  },
  // Failures show their state at once; no automatic background retries.
  retry: (_, _) => null,
);

final _logSummaryProvider = FutureProvider.autoDispose<LogSummary>((ref) async {
  // Each action changes the activity and with it the summary.
  ref.watch(recentActivityProvider);
  final admin = ref.watch(signedInUserProvider);
  if (admin == null) throw StateError('Session unavailable');
  return ref.read(adminActivityRepositoryProvider).summary(admin);
}, retry: (_, _) => null);

/// S13 Reports & Content: review open reports, then suspend or dismiss with a
/// reason.
class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ur = isUrduContext(context);
    final text = AppLocalizations.of(context);
    final reports = ref.watch(adminReportsProvider);
    final open = [
      for (final report in reports.value ?? const <ModerationReport>[])
        if (report.status == ReportStatus.open) report,
    ]..sort((a, b) => a.reportedAt.compareTo(b.reportedAt));
    final closed = [
      for (final report in reports.value ?? const <ModerationReport>[])
        if (report.status != ReportStatus.open) report,
    ];

    // The one that waits longest stands at the top of the page.
    final first = open.firstOrNull;
    return AdminPage(
      tab: AdminTab.reports,
      title: ur ? 'رپورٹس اور مواد' : 'Reports & Content',
      head: PageHead(
        scene: HeadScene.khyber,
        // There are red things on it.
        tone: FieldTone.pill,
        titleSize: 24,
        sheetAt: 169,
        object: const HeadObject('flag', size: 141, top: 58.8, end: 6),
        bigSize: 23,
        big: !reports.hasValue
            ? null
            : first == null
            ? (ur ? 'کوئی کھلی رپورٹ نہیں' : 'No open reports')
            : _reportedName(context, first),
        small: first == null ? null : _own(first.reason, ur),
      ),
      chip: reports.hasValue
          ? HaqChip(
              text.adminOpenCount(open.length),
              tone: open.isEmpty ? HaqTone.mint : HaqTone.red,
            )
          : const SizedBox.shrink(),
      children: [
        ...reports.when(
          // Try again and the reload after an action show that they are
          // working.
          skipLoadingOnRefresh: false,
          loading: () => const [LinearProgressIndicator()],
          error: (_, _) => [
            HaqEmptyState(
              title: ur
                  ? 'رپورٹس لوڈ نہیں ہو سکیں'
                  : 'Reports could not be loaded',
              body: ur ? 'دوبارہ کوشش کریں۔' : 'Try again.',
              actionLabel: text.retry,
              onAction: () => ref.invalidate(adminReportsProvider),
            ),
          ],
          data: (_) => [
            for (final report in open) ...[
              _ReportCard(report: report, titled: report != first, ur: ur),
              const HaqLine(),
            ],
          ],
        ),
        const _SummaryAudit(),
        const AdminActivityLog(),
        HaqSection(
          title: text.adminRules,
          child: HaqBullets([text.adminRuleFlag, text.adminRuleLog]),
        ),
        if (reports.hasValue)
          HaqSection(
            title: text.adminClosed,
            gap: 2,
            child: closed.isEmpty
                ? Text(ur ? 'ابھی کوئی بند رپورٹ نہیں۔' : 'No closed reports.')
                : HaqRows([
                    for (final report in closed)
                      HaqLinkRow(
                        label: _own(_reportedName(context, report), ur),
                        end: Text(
                          _statusLabel(report.status, ur),
                          style: Theme.of(context).textTheme.bodyMedium!
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                        onTap: () => _openReport(context, report, null),
                      ),
                  ]),
          ),
        const _LogSummaryCard(),
        const CitizenReportsSection(),
      ],
    );
  }
}

String _reportedName(BuildContext context, ModerationReport report) =>
    report.lawyerName ?? AppLocalizations.of(context).adminReviewUnnamed;

/// Shows [report], with the reason and the button for [decision].
Future<void> _openReport(
  BuildContext context,
  ModerationReport report,
  ReportDecision? decision,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // A drag closes a sheet without asking, and the reason would be lost.
  enableDrag: false,
  builder: (_) => _ReportSheet(
    report: report,
    decision: decision,
    ur: isUrduContext(context),
  ),
);

class _SummaryAudit extends ConsumerWidget {
  const _SummaryAudit();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final audit = ref.watch(articleAuditProvider);
    final content = audit.value;
    final done = [
      for (final (:article, :review) in content ?? const <ArticleAudit>[])
        if (review != null && review.textHash == articleTextHash(article))
          review,
    ];
    final style = Theme.of(context).textTheme.bodyMedium!
        .copyWith(color: HaqPalette.of(context).inkSoft);
    return HaqSection(
      title: text.adminSummaryAudit,
      gap: 8,
      end: content == null
          ? null
          : HaqChip(
              text.adminSummaryCount(done.length, content.length),
              tone: done.isEmpty ? HaqTone.gold : HaqTone.mint,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          if (done.isEmpty)
            Text(
              content != null
                  ? text.adminSummaryNone
                  : audit.hasError
                  ? text.notLoaded
                  : text.loading,
              style: style,
            ),
          for (final review in done)
            Text(
              text.adminSummaryBy(
                review.articleNo,
                isolated(review.reviewer),
                _date(review.reviewedOn, ur),
              ),
              style: style,
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => LeaveScope.openTab(context, adminContentPath),
              child: Text(text.adminSummaryOpen),
            ),
          ),
        ],
      ),
    );
  }
}

String _date(DateTime day, bool ur) =>
    _own(DateFormat('d MMM yyyy').format(day), ur);

/// What a person wrote, or a date, in its own order after an Urdu label.
String _own(String value, bool ur) => ur ? isolated(value) : value;

class _LogSummaryCard extends ConsumerWidget {
  const _LogSummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    return HaqSection(
      title: text.adminLogSummary,
      gap: 2,
      child: ref
          .watch(_logSummaryProvider)
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => Text(text.notLoaded),
            data: (log) => HaqRows([
              HaqFact(text.adminApprovalsToday, '${log.approvalsToday}'),
              HaqFact(text.adminRejectionsToday, '${log.rejectionsToday}'),
              HaqFact(text.adminSuspensionsWeek, '${log.suspensionsThisWeek}'),
            ]),
          ),
    );
  }
}

/// "Report: name", as the design titles a report card.
String _reportTitle(BuildContext context, ModerationReport report, bool ur) {
  final name = _reportedName(context, report);
  return ur ? 'رپورٹ: $name' : 'Report: $name';
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.titled,
    required this.ur,
  });
  final ModerationReport report;

  /// Not for the report whose name stands at the top of the page.
  final bool titled;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final date = _date(report.reportedAt.toLocal(), ur);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 9,
      children: [
        if (titled)
          // The reason stands at the end of the row, or under a long name.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(_reportTitle(context, report, ur), style: texts.titleMedium),
              HaqChip(_own(report.reason, ur), tone: HaqTone.red),
            ],
          ),
        if (report.reporters > 0)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: HaqChip(
              text.adminFlagged(report.reporters),
              tone: HaqTone.red,
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            if (report.details case final details?)
              Text(
                isolatedLines('“$details”'),
                style: texts.bodyLarge!.copyWith(
                  fontSize: ur ? null : 16.5,
                  height: ur ? null : 24 / 16.5,
                ),
              ),
            Text(
              '${text.adminReportedByCitizen}$midDot$date',
              style: texts.bodySmall!.copyWith(color: p.mute),
            ),
          ],
        ),
        HaqKeyPair(
          FilledButton(
            style: haqKey(context, kind: KeyKind.danger),
            onPressed: () =>
                _openReport(context, report, ReportDecision.suspend),
            child: Text(
              ur ? 'وکیل معطل کریں' : 'Suspend Lawyer',
              textAlign: TextAlign.center,
            ),
          ),
          OutlinedButton(
            onPressed: () =>
                _openReport(context, report, ReportDecision.dismiss),
            child: Text(
              ur ? 'خارج کریں' : 'Dismiss',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}

String _statusLabel(ReportStatus status, bool ur) => switch (status) {
  ReportStatus.open => ur ? 'کھلی' : 'Open',
  ReportStatus.actionTaken => ur ? 'کارروائی ہوئی' : 'Action taken',
  ReportStatus.dismissed => ur ? 'خارج' : 'Dismissed',
};

/// The reason for the action on one report. The action stays disabled until the
/// reason is valid, and closed reports show none. The sheet closes with
/// a success message only when the server has confirmed the action.
class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({
    required this.report,
    required this.decision,
    required this.ur,
  });
  final ModerationReport report;

  /// What was pressed on the card. Null for a closed report.
  final ReportDecision? decision;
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
    // The number on the bell.
    ref.invalidate(overviewCountsProvider);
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
        // The sheet ends above the keyboard.
        child: SafeArea(
          minimum: MediaQuery.viewInsetsOf(context),
          child: SingleChildScrollView(
            padding: sheetMargins,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _reportTitle(context, report, ur),
                  style: theme.textTheme.titleMedium,
                ),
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
                  LabeledField(
                    label: ur ? 'اس کارروائی کی وجہ' : 'Reason for this action',
                    child: TextField(
                      enableIMEPersonalizedLearning: false,
                      controller: _reason,
                      enabled: _step.isOpen,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: reportResolutionReasonMaxLength,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        errorText: tooLong
                            ? (ur
                                  ? 'وجہ $reportResolutionReasonMaxLength حروف کے اندر رکھیں۔'
                                  : 'Keep the reason within $reportResolutionReasonMaxLength characters.')
                            : null,
                      ),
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
                    style: widget.decision == ReportDecision.suspend
                        ? haqKey(context, kind: KeyKind.danger)
                        : null,
                    onPressed: _canAct ? () => _act(widget.decision!) : null,
                    child: Text(
                      widget.decision == ReportDecision.suspend
                          ? (ur ? 'وکیل معطل کریں' : 'Suspend Lawyer')
                          : (ur ? 'خارج کریں' : 'Dismiss'),
                    ),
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
        suspensionTitle(name, ur),
        suspensionLines(name, ur, closesReport: true),
        ur ? 'وکیل معطل کریں' : 'Suspend Lawyer',
      ),
    };
    return ConfirmActionDialog(
      title: title,
      lines: lines,
      confirm: confirm,
      ur: ur,
      suspends: suspend,
    );
  }
}
