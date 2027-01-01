import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../domain/legal_case.dart';
import 'case_providers.dart';

String stageLabel(BuildContext context, CaseStage stage) => switch (stage) {
  CaseStage.filed => context.l10n.stageFiled,
  CaseStage.hearing => context.l10n.stageHearing,
  CaseStage.evidence => context.l10n.stageEvidence,
  CaseStage.arguments => context.l10n.stageArguments,
  CaseStage.judgment => context.l10n.stageJudgment,
  CaseStage.closed => context.l10n.stageClosed,
};

class StageProgress extends StatelessWidget {
  const StageProgress(this.stage, {super.key});

  final CaseStage stage;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 6,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              context.l10n.stageOf(
                stageLabel(context, stage),
                '${stage.index + 1}',
                '${CaseStage.values.length}',
              ),
              style: context.text.labelMedium,
            ),
          ),
          Text('${stage.percent}%', style: context.text.labelMedium),
        ],
      ),
      ProgressLine(stage.percent / 100),
    ],
  );
}

class NextHearingBanner extends ConsumerWidget {
  const NextHearingBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final upcoming = [
      for (final item
          in ref.watch(myCasesProvider).value ?? const <LegalCase>[])
        if (item.stage != CaseStage.closed &&
            (item.hearingAt?.isAfter(now) ?? false))
          item,
    ]..sort((a, b) => a.hearingAt!.compareTo(b.hearingAt!));
    final next = upcoming.firstOrNull;
    if (next == null) return const SizedBox.shrink();
    final c = context.haq;
    return HaqCard(
      color: c.warningBackground,
      borderColor: c.warningBackground,
      padding: EdgeInsets.zero,
      onTap: () => context.push('/lawyer/cases/${next.id}'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: BorderDirectional(start: BorderSide(color: c.gold, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.nextHearing(context.dateTime(next.hearingAt!)),
              style: context.text.labelLarge?.copyWith(color: c.warningInk),
            ),
            Text(
              '${next.title} · ${next.court}',
              style: context.text.bodySmall?.copyWith(color: c.warningInk),
            ),
          ],
        ),
      ),
    );
  }
}

class SharedCaseCard extends StatelessWidget {
  const SharedCaseCard(this.item, {super.key});

  final SharedCase item;

  @override
  Widget build(BuildContext context) => HaqCard.column(
    onTap: () => context.push('/shared-case/${item.id}'),
    children: [
      Text(item.title, style: context.text.titleSmall),
      Text('${item.lawyerName} · ${item.court}', style: context.text.bodySmall),
      StageProgress(item.stage),
      if (item.withdrawnAt != null) Text(context.l10n.sharingEnded),
      if (item.latestUpdate case final update?)
        Text(
          context.l10n.latestUpdate(update),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
    ],
  );
}

class UpdateTimeline extends ConsumerWidget {
  const UpdateTimeline(this.caseId, {this.showVisibility = false, super.key});

  final String caseId;
  final bool showVisibility;

  @override
  Widget build(BuildContext context, WidgetRef ref) => HaqCard.column(
    title: context.l10n.timeline,
    children: [
      AsyncView(
        value: ref.watch(caseUpdatesProvider(caseId)),
        onRetry: () => ref.invalidate(caseUpdatesProvider(caseId)),
        builder: (updates) => updates.isEmpty
            ? Text(context.l10n.noUpdates, style: context.text.bodySmall)
            : Column(
                spacing: 12,
                children: [
                  for (final update in updates)
                    SizedBox(
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              context.dateTime(update.postedAt),
                              if (showVisibility)
                                update.visibleToClient
                                    ? context.l10n.visibleToClient
                                    : context.l10n.onlyYou,
                            ].join(' · '),
                            style: context.text.bodySmall,
                          ),
                          Text(update.body),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    ],
  );
}

class SharedCaseScreen extends ConsumerWidget {
  const SharedCaseScreen(this.caseId, {super.key});

  final String caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.caseTitle,
      onRefresh: () async {
        ref.invalidate(sharedCasesProvider);
        ref.invalidate(caseUpdatesProvider(caseId));
      },
      children: [
        AsyncView(
          value: ref.watch(sharedCasesProvider),
          onRetry: () => ref.invalidate(sharedCasesProvider),
          builder: (cases) {
            final item = cases.where((item) => item.id == caseId).firstOrNull;
            if (item == null) {
              return MessageState(
                icon: LucideIcons.folderX,
                title: l.caseMissing,
              );
            }
            return Column(
              spacing: 12,
              children: [
                HaqCard.column(
                  title: item.title,
                  children: [
                    KeyValueRow(l.lawyer, item.lawyerName),
                    KeyValueRow(l.court, item.court),
                    if (item.hearingAt case final hearing?)
                      KeyValueRow(l.hearing, context.dateTime(hearing)),
                    KeyValueRow(l.sharedOn, context.date(item.sharedAt)),
                    StageProgress(item.stage),
                  ],
                ),
                if (item.withdrawnAt != null) InfoNote(l.sharingEndedBody),
                UpdateTimeline(caseId),
                InfoNote(l.progressNote),
              ],
            );
          },
        ),
      ],
    );
  }
}
