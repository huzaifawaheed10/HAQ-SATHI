import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../domain/legal_case.dart';
import 'case_providers.dart';
import 'case_widgets.dart';

class CasesScreen extends ConsumerWidget {
  const CasesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.myCases,
      actions: [
        PillButton(
          l.newCase,
          icon: LucideIcons.plus,
          tone: PillTone.solid,
          onTap: () => context.push('/lawyer/cases/new'),
        ),
      ],
      onRefresh: () async => ref.invalidate(myCasesProvider),
      children: [
        const NextHearingBanner(),
        AsyncView(
          value: ref.watch(myCasesProvider),
          onRetry: () => ref.invalidate(myCasesProvider),
          builder: (cases) => cases.isEmpty
              ? MessageState(
                  icon: LucideIcons.briefcase,
                  title: l.noCases,
                  message: l.noCasesBody,
                )
              : Column(
                  spacing: 12,
                  children: [for (final item in cases) _CaseCard(item)],
                ),
        ),
        InfoNote(l.visibilityNote),
      ],
    );
  }
}

class _CaseCard extends StatelessWidget {
  const _CaseCard(this.item);

  final LegalCase item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return HaqCard.column(
      onTap: () => context.push('/lawyer/cases/${item.id}'),
      children: [
        Text(item.title, style: context.text.titleSmall),
        Text(
          '${l.clientIs(item.clientName)} · ${item.court}',
          style: context.text.bodySmall,
        ),
        if (item.hearingAt case final hearing?) Pill(context.dateTime(hearing)),
        StageProgress(item.stage),
        FeeLine(item),
      ],
    );
  }
}

class FeeLine extends StatelessWidget {
  const FeeLine(this.item, {super.key});

  final LegalCase item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Text(
            item.payment == PaymentStatus.free
                ? l.freeCase
                : l.feeIs(context.rupees(item.feePaisa)),
          ),
        ),
        switch (item.payment) {
          PaymentStatus.unpaid => Pill(l.unpaid, tone: PillTone.urgent),
          PaymentStatus.paid => Pill(l.paid),
          PaymentStatus.free => Pill(l.free, tone: PillTone.gold),
        },
      ],
    );
  }
}

class CaseDetailScreen extends ConsumerStatefulWidget {
  const CaseDetailScreen(this.caseId, {super.key});

  final String caseId;

  @override
  ConsumerState<CaseDetailScreen> createState() => _CaseDetailScreenState();
}

class _CaseDetailScreenState extends ConsumerState<CaseDetailScreen> {
  final _update = TextEditingController();
  bool _visible = false;

  @override
  void dispose() {
    _update.dispose();
    super.dispose();
  }

  CaseRepository get _repository => ref.read(caseRepositoryProvider);

  void _refresh() {
    ref.invalidate(myCasesProvider);
    ref.invalidate(caseUpdatesProvider(widget.caseId));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cases = ref.watch(myCasesProvider);
    final item = cases.value
        ?.where((item) => item.id == widget.caseId)
        .firstOrNull;
    if (item == null) {
      return HaqScaffold(
        title: l.caseTitle,
        children: [
          AsyncView(
            value: cases,
            onRetry: _refresh,
            builder: (_) =>
                MessageState(icon: LucideIcons.folderX, title: l.caseMissing),
          ),
        ],
      );
    }
    final open = item.stage != CaseStage.closed;
    return HaqScaffold(
      title: l.caseTitle,
      onRefresh: () async => _refresh(),
      actions: [
        if (open)
          IconButton(
            tooltip: l.edit,
            icon: const Icon(LucideIcons.pencil),
            onPressed: () => context.push('/lawyer/cases/${item.id}/edit'),
          ),
      ],
      children: [
        HaqCard.column(
          title: item.title,
          children: [
            KeyValueRow(l.client, item.clientName),
            KeyValueRow(l.court, item.court),
            KeyValueRow(l.caseType, item.caseType),
            if (item.hearingAt case final hearing?)
              KeyValueRow(l.hearing, context.dateTime(hearing)),
            StageProgress(item.stage),
            if (item.stage.next case final next?)
              ActionButton(
                l.moveTo(stageLabel(context, next)),
                tone: ActionTone.soft,
                onPressed: () async {
                  final confirmed = await confirmDialog(
                    context,
                    title: l.moveTo(stageLabel(context, next)),
                    message: next == CaseStage.closed
                        ? l.closeCaseBody
                        : l.moveStageBody,
                    confirmLabel: l.confirm,
                  );
                  if (!confirmed) return;
                  await _repository.advance(item.id, next);
                  _refresh();
                },
              ),
          ],
        ),
        HaqCard.column(
          title: l.fee,
          children: [
            FeeLine(item),
            if (item.payment == PaymentStatus.unpaid)
              ActionButton(
                l.markPaid,
                tone: ActionTone.outline,
                onPressed: () async {
                  final confirmed = await confirmDialog(
                    context,
                    title: l.markPaid,
                    message: l.markPaidBody,
                    confirmLabel: l.markPaid,
                  );
                  if (!confirmed) return;
                  await _repository.markPaid(item.id);
                  _refresh();
                },
              ),
            Text(l.noPaymentsNote, style: context.text.bodySmall),
          ],
        ),
        if (item.privateNotes?.isNotEmpty ?? false)
          HaqCard.column(
            title: l.privateNotes,
            children: [Text(item.privateNotes!)],
          ),
        HaqCard.column(
          title: l.clientSharing,
          children: [
            Text(
              item.isShared
                  ? l.sharedWith(item.sharedWithName ?? item.clientName)
                  : item.shareWithdrawnAt != null
                  ? l.sharingEnded
                  : l.notShared,
            ),
            if (item.isShared)
              ActionButton(
                l.stopSharing,
                tone: ActionTone.dangerSoft,
                onPressed: () async {
                  if (await withdrawCase(context, ref, item.id)) _refresh();
                },
              ),
          ],
        ),
        if (open)
          HaqCard.column(
            title: l.quickUpdate,
            children: [
              LabeledField(
                label: l.updateText,
                controller: _update,
                maxLines: 4,
                maxLength: 4000,
              ),
              SwitchRow(
                label: l.visibleToClient,
                subtitle: item.isShared ? null : l.shareNeeded,
                value: _visible && item.isShared,
                onChanged: item.isShared
                    ? (value) => setState(() => _visible = value)
                    : null,
              ),
              ActionButton(
                l.postUpdate,
                onPressed: () async {
                  if (_update.text.trim().isEmpty) {
                    return showMessage(context, l.writeUpdate);
                  }
                  await _repository.postUpdate(
                    item.id,
                    _update.text.trim(),
                    visible: _visible && item.isShared,
                  );
                  _update.clear();
                  _refresh();
                },
              ),
            ],
          ),
        UpdateTimeline(item.id, showVisibility: true),
      ],
    );
  }
}

Future<bool> withdrawCase(
  BuildContext context,
  WidgetRef ref,
  String caseId,
) async {
  final l = context.l10n;
  final confirmed = await confirmDialog(
    context,
    title: l.stopSharingCase,
    message: l.stopSharingCaseBody,
    confirmLabel: l.stopSharing,
    danger: true,
  );
  if (!confirmed || !context.mounted) return false;
  return runAction(
    context,
    () => ref.read(caseRepositoryProvider).withdrawSharing(caseId),
  );
}
