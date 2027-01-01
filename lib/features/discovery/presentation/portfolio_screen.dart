import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/platform/device_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/domain/session.dart';
import '../../auth/presentation/account_state_screens.dart';
import '../../auth/presentation/session_providers.dart';
import '../domain/lawyer.dart';
import 'discovery_providers.dart';
import 'lawyer_widgets.dart';

/// Loads one listed lawyer and handles loading, failure and unlisting.
class LawyerPage extends ConsumerWidget {
  const LawyerPage({
    required this.lawyerId,
    required this.title,
    required this.builder,
    this.citizenOnly = false,
    super.key,
  });

  final String lawyerId;
  final String title;
  final bool citizenOnly;
  final List<Widget> Function(BuildContext, Lawyer, double?) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).value;
    if (citizenOnly && session?.status?.role != AccountRole.citizen) {
      return HaqScaffold(
        title: title,
        centered: true,
        children: const [SignInPrompt()],
      );
    }
    final lawyers = ref.watch(listedLawyersProvider);
    final lawyer = lawyers.value
        ?.where((item) => item.id == lawyerId)
        .firstOrNull;
    if (lawyer == null) {
      return HaqScaffold(
        title: title,
        children: [
          AsyncView(
            value: lawyers,
            onRetry: () => ref.invalidate(listedLawyersProvider),
            builder: (_) => MessageState(
              icon: LucideIcons.userX,
              title: context.l10n.lawyerUnlisted,
            ),
          ),
        ],
      );
    }
    final ranked = rankLawyers(
      [lawyer],
      LawyerFilter(
        city: ref.watch(lawyerFilterProvider).city,
        availableOnly: false,
      ),
      origin: ref.watch(liveLocationProvider),
    );
    return HaqScaffold(
      title: title,
      actions: [Pill(context.l10n.verified, round: true)],
      children: builder(context, lawyer, ranked.firstOrNull?.distanceKm),
    );
  }
}

class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen(this.lawyerId, {super.key});

  final String lawyerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return LawyerPage(
      lawyerId: lawyerId,
      title: l.advocateProfile,
      builder: (context, lawyer, km) => [
        LawyerHeader(lawyer, distanceKm: km),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            Pill(
              lawyer.available ? l.available : l.notAvailable,
              tone: lawyer.available ? PillTone.mint : PillTone.outline,
            ),
            if (lawyer.takesFreeCases) Pill(l.freeCases, tone: PillTone.gold),
          ],
        ),
        TileGrid(
          children: [
            StatTile(
              l.experience,
              l.yearsShort(lawyer.experienceYears),
              centered: true,
            ),
            StatTile(
              l.consultationFee,
              feeText(context, lawyer.feePaisa),
              centered: true,
            ),
          ],
        ),
        if (lawyer.bio?.isNotEmpty ?? false)
          HaqCard.column(title: l.about, children: [Text(lawyer.bio!)]),
        if (lawyer.areas.isNotEmpty)
          HaqCard.column(
            title: l.practiceAreas,
            children: [
              PillWrap([
                for (final area in lawyer.areas)
                  area.name(urdu: context.isUrdu),
              ]),
            ],
          ),
        if (lawyer.courts.isNotEmpty || lawyer.languages.isNotEmpty)
          HaqCard.column(
            title: l.courtsLanguages,
            children: [
              PillWrap([
                ...lawyer.courts,
                for (final code in lawyer.languages)
                  spokenLanguages[code] ?? code,
              ]),
            ],
          ),
        if (lawyer.education?.isNotEmpty ?? false)
          HaqCard.column(
            title: l.education,
            children: [Text(lawyer.education!)],
          ),
        if (lawyer.caseHighlights?.isNotEmpty ?? false)
          HaqCard.column(
            title: l.caseHighlights,
            children: [
              BulletList(
                lawyer.caseHighlights!
                    .split('\n')
                    .where((line) => line.trim().isNotEmpty),
              ),
              Text(l.highlightsNote, style: context.text.bodySmall),
            ],
          ),
        if ((lawyer.officeAddress?.isNotEmpty ?? false) || lawyer.hasPin)
          HaqCard.column(
            title: l.office,
            children: [
              if (lawyer.officeAddress case final address?) Text(address),
              if (lawyer.officeHours case final hours?)
                Text(hours, style: context.text.labelMedium),
              ActionButton(
                l.getDirections,
                icon: LucideIcons.navigation,
                tone: ActionTone.outline,
                onPressed: () async {
                  final opened = await ref
                      .read(externalAppsProvider)
                      .directions(
                        pin: lawyer.hasPin ? lawyer.place : null,
                        address: '${lawyer.officeAddress}, ${lawyer.city}',
                      );
                  if (!opened && context.mounted) {
                    showMessage(context, l.noAppFound);
                  }
                },
              ),
            ],
          ),
        ActionButton(
          l.sendRequest,
          onPressed: lawyer.available
              ? () async => context.push('/lawyers/$lawyerId/request')
              : null,
        ),
        ActionButton(
          l.reportLawyer,
          tone: ActionTone.outline,
          icon: LucideIcons.flag,
          onPressed: () async => context.push('/lawyers/$lawyerId/report'),
        ),
      ],
    );
  }
}

class ReportLawyerScreen extends ConsumerStatefulWidget {
  const ReportLawyerScreen(this.lawyerId, {super.key});

  final String lawyerId;

  @override
  ConsumerState<ReportLawyerScreen> createState() => _ReportLawyerScreenState();
}

class _ReportLawyerScreenState extends ConsumerState<ReportLawyerScreen> {
  /// Stored in English so administrators can group reports.
  static const _reasons = [
    'Asked for money outside the agreed fee',
    'Rude or unprofessional',
    'Fake or wrong information',
    'Other',
  ];
  final _details = TextEditingController();
  int? _reason;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final labels = [l.reason1, l.reason2, l.reason3, l.reason4];
    return LawyerPage(
      lawyerId: widget.lawyerId,
      title: l.reportLawyer,
      citizenOnly: true,
      builder: (context, lawyer, _) => [
        HaqCard(child: LawyerHeader(lawyer)),
        FieldLabel(l.reason),
        RadioGroup<int>(
          groupValue: _reason,
          onChanged: (value) => setState(() => _reason = value),
          child: Column(
            children: [
              for (final (index, label) in labels.indexed)
                RadioListTile<int>(
                  value: index,
                  title: Text(label),
                  contentPadding: EdgeInsets.zero,
                ),
            ],
          ),
        ),
        LabeledField(
          label: l.detailsOptional,
          controller: _details,
          hint: l.whatHappened,
          maxLines: 6,
          maxLength: 4000,
        ),
        InfoNote(l.reportNote),
        ActionButton(
          l.sendToAdmin,
          onPressed: _reason == null
              ? null
              : () async {
                  final confirmed = await confirmDialog(
                    context,
                    title: l.reportLawyer,
                    message: l.reportConfirm(lawyer.name),
                    confirmLabel: l.sendToAdmin,
                  );
                  if (!confirmed) return;
                  final details = _details.text.trim();
                  await ref
                      .read(lawyerDirectoryProvider)
                      .report(
                        ref.read(userIdProvider)!,
                        lawyer.id,
                        _reasons[_reason!],
                        details.isEmpty ? null : details,
                      );
                  if (context.mounted) {
                    showMessage(context, l.reportSent);
                    context.pop();
                  }
                },
        ),
      ],
    );
  }
}
