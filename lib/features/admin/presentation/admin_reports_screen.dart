import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/report_moderation_repository.dart';
import '../domain/report_moderation.dart';
import 'admin_activity_list.dart';

final adminReportsProvider = FutureProvider.autoDispose<List<ModerationReport>>(
  (ref) async {
    final auth = ref.watch(authenticationControllerProvider);
    if (auth is! AuthenticationAuthenticated) {
      throw const ModerationNotConnected();
    }
    return ref
        .read(reportModerationRepositoryProvider)
        .reports(auth.identity.userId);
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
      loading: () => const LinearProgressIndicator(),
      error: (error, _) {
        if (error is ModerationNotConnected) {
          return HaqEmptyState(
            icon: Icons.report_outlined,
            title: ur
                ? 'رپورٹس ابھی منسلک نہیں'
                : 'Reports are not connected yet',
            body: ur ? 'رپورٹس کی سروس منسلک ہونے کے بعد یہاں دکھائی دیں گی۔' : 'Reports will appear here once the moderation service is connected.',
          );
        }
        return HaqEmptyState(
          icon: Icons.error_outline,
          title: ur ? 'رپورٹس لوڈ نہیں ہو سکیں' : 'Reports could not be loaded',
          body: ur ? 'دوبارہ کوشش کریں۔' : 'Try again.',
          actionLabel: ur ? 'دوبارہ کوشش کریں' : 'Try again',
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
          onPressed: () => context.go(adminOverviewPath),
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
        builder: (_) => _ReportSheet(report: report, ur: ur),
      ),
      child: EntryCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(child: HaqNotConnectedNote()),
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
/// reason is valid, and closed reports show no actions.
class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({required this.report, required this.ur});
  final ModerationReport report;
  final bool ur;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  final _reason = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool get _open => widget.report.status == ReportStatus.open;
  bool get _canAct => _open && !_busy && isValidResolutionReason(_reason.text);

  Future<void> _resolve(ReportDecision decision) async {
    final ur = widget.ur;
    final suspend = decision == ReportDecision.suspend;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          suspend
              ? (ur ? 'وکیل معطل کریں؟' : 'Suspend this lawyer?')
              : (ur ? 'یہ رپورٹ خارج کریں؟' : 'Dismiss this report?'),
        ),
        content: Text(
          suspend
              ? (ur
                    ? 'اس وکیل کو معطل کیا جائے گا۔'
                    : 'This lawyer will be suspended.')
              : (ur
                    ? 'یہ رپورٹ بند ہو جائے گی۔'
                    : 'This report will be closed without action.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(ur ? 'منسوخ' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              suspend
                  ? (ur ? 'وکیل معطل کریں' : 'Suspend Lawyer')
                  : (ur ? 'خارج کریں' : 'Dismiss'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final auth = ref.read(authenticationControllerProvider);
    if (auth is! AuthenticationAuthenticated) return;
    final repo = ref.read(reportModerationRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final reason = _reason.text.trim();
    setState(() => _busy = true);
    try {
      await repo.resolve(
        auth.identity.userId,
        widget.report,
        decision: decision,
        reason: reason,
      );
      if (!mounted) return;
      ref.invalidate(adminReportsProvider);
      Navigator.of(context).pop();
    } on ModerationNotConnected {
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ur
                ? 'یہ کارروائی ابھی منسلک نہیں ہے۔'
                : 'This action is not connected yet.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ur
                ? 'کارروائی مکمل نہیں ہو سکی۔ دوبارہ کوشش کریں۔'
                : 'The action could not be completed. Try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ur = widget.ur;
    final theme = Theme.of(context);
    final report = widget.report;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: HaqNotConnectedNote(),
              ),
              const SizedBox(height: 8),
              Text(ur ? 'وجہ' : 'Reason', style: theme.textTheme.labelLarge),
              Text(report.reason),
              if (report.details?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Text(
                  ur ? 'تفصیل' : 'Details',
                  style: theme.textTheme.labelLarge,
                ),
                Text(report.details!),
              ],
              const SizedBox(height: 16),
              if (_open) ...[
                TextField(
                  controller: _reason,
                  enabled: !_busy,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: reportResolutionReasonMaxLength,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: ur
                        ? 'اس کارروائی کی وجہ'
                        : 'Reason for this action',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: HaqPalette.urgentRed,
                  ),
                  onPressed: _canAct
                      ? () => _resolve(ReportDecision.suspend)
                      : null,
                  child: Text(ur ? 'وکیل معطل کریں' : 'Suspend Lawyer'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _canAct
                      ? () => _resolve(ReportDecision.dismiss)
                      : null,
                  child: Text(ur ? 'خارج کریں' : 'Dismiss'),
                ),
              ] else
                Text(ur ? 'یہ رپورٹ بند ہو چکی ہے۔' : 'This report is closed.'),
              const SizedBox(height: 12),
              Text(
                ur
                    ? 'ہر کارروائی آڈٹ لاگ میں شامل ہوتی ہے۔'
                    : 'Every action is added to the audit log.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
