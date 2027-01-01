import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/domain/session.dart';
import '../../discovery/domain/lawyer.dart';
import '../../profile/presentation/settings_widgets.dart';
import '../domain/admin.dart';
import 'admin_providers.dart';

String lawyerStatusLabel(BuildContext context, LawyerStatus status) =>
    switch (status) {
      LawyerStatus.pending => context.l10n.pending,
      LawyerStatus.verified => context.l10n.verified,
      LawyerStatus.rejected => context.l10n.rejected,
      LawyerStatus.suspended => context.l10n.suspended,
    };

class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.adminOverview,
      scene: HeaderScene.islamia,
      actions: [
        IconButton(
          tooltip: l.auditLog,
          onPressed: () => context.push('/admin/audit'),
          icon: const Icon(LucideIcons.history),
        ),
      ],
      onRefresh: () async => ref.invalidate(adminOverviewProvider),
      children: [
        AsyncView(
          value: ref.watch(adminOverviewProvider),
          onRetry: () => ref.invalidate(adminOverviewProvider),
          builder: (data) => Column(
            spacing: 12,
            children: [
              TileGrid(
                children: [
                  for (final status in LawyerStatus.values)
                    StatTile(
                      lawyerStatusLabel(context, status),
                      '${data.lawyersByStatus[status.name] ?? 0}',
                      color: switch (status) {
                        LawyerStatus.pending => context.haq.gold,
                        LawyerStatus.suspended => context.haq.urgentInk,
                        _ => null,
                      },
                    ),
                  StatTile(
                    l.openReports,
                    '${data.openReports}',
                    color: context.haq.urgentInk,
                  ),
                  StatTile(
                    l.allRequests,
                    '${data.requestsByStatus.values.fold(0, (a, b) => a + b)}',
                  ),
                  StatTile(l.savedQuestions, '${data.savedQuestions}'),
                  StatTile(l.questionsWeek, '${data.questionsThisWeek}'),
                ],
              ),
              _CountCard(l.lawyersByCity, data.lawyersByCity),
              _CountCard(l.topArticles, {
                for (final entry in data.topArticles.entries)
                  l.articleShort(entry.key): entry.value,
              }),
            ],
          ),
        ),
        const DisplaySettingsCard(),
        const AccountActionsCard(),
      ],
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard(this.title, this.counts);

  final String title;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) => counts.isEmpty
      ? const SizedBox.shrink()
      : HaqCard.column(
          title: title,
          children: [
            for (final entry in counts.entries) ...[
              KeyValueRow(
                entry.key.isEmpty ? context.l10n.cityMissing : entry.key,
                '${entry.value}',
              ),
              ProgressLine(entry.value / counts.values.reduce(math.max)),
            ],
          ],
        );
}

class AdminLawyersScreen extends ConsumerStatefulWidget {
  const AdminLawyersScreen({super.key});

  @override
  ConsumerState<AdminLawyersScreen> createState() => _AdminLawyersScreenState();
}

class _AdminLawyersScreenState extends ConsumerState<AdminLawyersScreen> {
  LawyerStatus _status = LawyerStatus.pending;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.lawyerVerification,
      onRefresh: () async => ref.invalidate(adminApplicationsProvider),
      subHeader: ChoiceChips(
        tabs: true,
        options: {
          for (final status in LawyerStatus.values)
            status: lawyerStatusLabel(context, status),
        },
        selected: {_status},
        onSelected: (value) => setState(() => _status = value),
      ),
      children: [
        AsyncView(
          value: ref.watch(adminApplicationsProvider(_status)),
          onRetry: () => ref.invalidate(adminApplicationsProvider),
          builder: (items) => items.isEmpty
              ? MessageState(
                  icon: LucideIcons.shieldCheck,
                  title: l.nothingHere,
                )
              : Column(
                  spacing: 12,
                  children: [
                    for (final item in items)
                      HaqCard.column(
                        onTap: () =>
                            context.push('/admin/lawyers/${item.userId}'),
                        children: [
                          Row(
                            spacing: 12,
                            children: [
                              InitialsAvatar(item.name),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: context.text.titleSmall,
                                    ),
                                    Text(
                                      '${item.barCouncil} · ${item.license}',
                                      style: context.text.bodySmall,
                                    ),
                                    Text(
                                      context.date(item.submittedAt),
                                      style: context.text.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(LucideIcons.chevronRight),
                            ],
                          ),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class AdminLawyerScreen extends ConsumerWidget {
  const AdminLawyerScreen(this.userId, {super.key});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.reviewApplication,
      children: [
        AsyncView(
          value: ref.watch(adminApplicationProvider(userId)),
          onRetry: () => ref.invalidate(adminApplicationProvider(userId)),
          builder: (detail) => _ApplicationBody(detail),
        ),
      ],
    );
  }
}

class _ApplicationBody extends ConsumerWidget {
  const _ApplicationBody(this.detail);

  final ApplicationDetail detail;

  void _refresh(WidgetRef ref) {
    ref.invalidate(adminApplicationProvider);
    ref.invalidate(adminApplicationsProvider);
    ref.invalidate(adminOverviewProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final summary = detail.summary;
    final repository = ref.watch(adminRepositoryProvider);

    Future<void> withReason(
      String title,
      Future<void> Function(String reason) action, {
      String? message,
      bool danger = true,
    }) async {
      final reason = await promptDialog(
        context,
        title: title,
        label: l.reason,
        message: message,
        confirmLabel: l.confirm,
        danger: danger,
      );
      if (reason == null) return;
      await action(reason);
      _refresh(ref);
      if (context.mounted) showMessage(context, l.done);
    }

    return Column(
      spacing: 12,
      children: [
        HaqCard.column(
          title: summary.name,
          children: [
            KeyValueRow(l.status, lawyerStatusLabel(context, summary.status)),
            KeyValueRow(l.barCouncil, summary.barCouncil),
            KeyValueRow(l.licenseNumber, summary.license),
            KeyValueRow(l.submitted, context.date(summary.submittedAt)),
            if (detail.rejectionReason case final reason?)
              KeyValueRow(l.rejectionReason, reason),
            if (detail.suspensionReason case final reason?)
              KeyValueRow(l.suspensionReason, reason),
          ],
        ),
        for (final closure in detail.priorClosures)
          InfoNote(
            [
              l.priorClosure(context.date(closure.closedAt), closure.reports),
              if (closure.wasSuspended) l.priorSuspended,
            ].join(' '),
            warning: true,
          ),
        HaqCard.column(
          title: l.profile,
          children: [
            KeyValueRow(l.city, summary.city),
            KeyValueRow(l.experience, l.yearsShort(detail.experienceYears)),
            for (final (label, value) in [
              (l.practiceAreas, detail.areas.join(', ')),
              (l.courts, detail.courts.join(', ')),
              (
                l.languages,
                detail.languages
                    .map((code) => spokenLanguages[code] ?? code)
                    .join(', '),
              ),
              (l.education, detail.education ?? ''),
              (l.about, detail.bio ?? ''),
              (l.office, detail.officeAddress ?? ''),
              (l.caseHighlights, detail.caseHighlights ?? ''),
            ])
              if (value.isNotEmpty) KeyValueRow(label, value),
          ],
        ),
        if (summary.status == LawyerStatus.pending) ...[
          InfoNote(l.verifyNote),
          ActionButton(
            l.approve,
            onPressed: () async {
              final license = await promptDialog(
                context,
                title: l.approve,
                label: l.licenseNumber,
                message: l.approveBody,
                confirmLabel: l.approve,
              );
              if (license == null) return;
              await repository.approve(summary.userId, license);
              _refresh(ref);
              if (context.mounted) showMessage(context, l.done);
            },
          ),
          ActionButton(
            l.reject,
            tone: ActionTone.dangerSoft,
            onPressed: () => withReason(
              l.reject,
              (reason) => repository.reject(summary.userId, reason),
              message: l.reasonShown,
            ),
          ),
        ],
        if (summary.status == LawyerStatus.verified)
          ActionButton(
            l.suspend,
            tone: ActionTone.danger,
            onPressed: () => withReason(
              l.suspend,
              (reason) => repository.suspend(summary.userId, reason),
              message: l.suspendBody,
            ),
          ),
        if (summary.status == LawyerStatus.suspended) ...[
          ActionButton(
            l.reinstateListed,
            onPressed: () => withReason(
              l.reinstateListed,
              (reason) =>
                  repository.reinstate(summary.userId, reason, list: true),
              danger: false,
            ),
          ),
          ActionButton(
            l.reinstateHidden,
            tone: ActionTone.outline,
            onPressed: () => withReason(
              l.reinstateHidden,
              (reason) =>
                  repository.reinstate(summary.userId, reason, list: false),
              danger: false,
            ),
          ),
        ],
      ],
    );
  }
}

class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  ReportStatus _status = ReportStatus.open;

  Future<void> _resolve(LawyerReport report, {required bool suspend}) async {
    final l = context.l10n;
    final title = suspend ? l.suspendLawyer : l.dismissReport;
    final reason = await promptDialog(
      context,
      title: title,
      label: l.reason,
      message: suspend ? l.suspendBody : null,
      confirmLabel: l.confirm,
      danger: suspend,
    );
    if (reason == null) return;
    await ref
        .read(adminRepositoryProvider)
        .resolveReport(report.id, reason, suspend: suspend);
    ref.invalidate(adminReportsProvider);
    ref.invalidate(adminApplicationsProvider);
    ref.invalidate(adminOverviewProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.reports,
      onRefresh: () async => ref.invalidate(adminReportsProvider),
      subHeader: ChoiceChips(
        tabs: true,
        options: {
          ReportStatus.open: l.reportOpen,
          ReportStatus.dismissed: l.reportDismissed,
          ReportStatus.actionTaken: l.reportActed,
        },
        selected: {_status},
        onSelected: (value) => setState(() => _status = value),
      ),
      children: [
        AsyncView(
          value: ref.watch(adminReportsProvider(_status)),
          onRetry: () => ref.invalidate(adminReportsProvider),
          builder: (items) => items.isEmpty
              ? MessageState(icon: LucideIcons.flag, title: l.nothingHere)
              : Column(
                  spacing: 12,
                  children: [
                    for (final report in items)
                      HaqCard.column(
                        title: report.lawyerName,
                        children: [
                          Text(
                            '${context.date(report.createdAt)} · '
                            '${l.reportCount(report.reportCount)}',
                            style: context.text.bodySmall,
                          ),
                          Text(report.reason, style: context.text.labelLarge),
                          if (report.details case final details?) Text(details),
                          if (report.resolution case final text?)
                            KeyValueRow(l.decision, text),
                          if (report.status == ReportStatus.open)
                            Row(
                              spacing: 8,
                              children: [
                                Expanded(
                                  child: ActionButton(
                                    l.dismissReport,
                                    tone: ActionTone.soft,
                                    onPressed: () =>
                                        _resolve(report, suspend: false),
                                  ),
                                ),
                                Expanded(
                                  child: ActionButton(
                                    l.suspendLawyer,
                                    tone: ActionTone.danger,
                                    onPressed: () =>
                                        _resolve(report, suspend: true),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                  ],
                ),
        ),
        InfoNote(l.reportsNote),
      ],
    );
  }
}

class AdminAuditScreen extends ConsumerWidget {
  const AdminAuditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.auditLog,
      onRefresh: () async => ref.invalidate(adminAuditProvider),
      children: [
        AsyncView(
          value: ref.watch(adminAuditProvider),
          onRetry: () => ref.invalidate(adminAuditProvider),
          builder: (events) => events.isEmpty
              ? MessageState(icon: LucideIcons.history, title: l.nothingHere)
              : Column(
                  spacing: 10,
                  children: [
                    for (final event in events)
                      HaqCard.column(
                        children: [
                          // Stored action codes stay as recorded.
                          Text(
                            event.action.replaceAll('_', ' '),
                            style: context.text.labelLarge,
                          ),
                          Text(
                            '${context.dateTime(event.occurredAt)} · '
                            '${event.targetType} ${event.targetId}',
                            style: context.text.bodySmall,
                          ),
                          if (event.reason case final reason?) Text(reason),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
