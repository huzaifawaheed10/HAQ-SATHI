import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../domain/lawyer.dart';

String lawyerSubtitle(BuildContext context, Lawyer lawyer, [double? km]) => [
  if (lawyer.areas.isNotEmpty) lawyer.areas.first.name(urdu: context.isUrdu),
  if (lawyer.city.isNotEmpty) lawyer.city,
  // City-centre distances are estimates and must not look exact.
  if (km != null)
    lawyer.hasPin
        ? context.l10n.kmAway(km.toStringAsFixed(1))
        : context.l10n.kmAwayAbout(km.round().toString()),
].join(' · ');

String feeText(BuildContext context, int paisa) =>
    paisa == 0 ? context.l10n.noFeeSet : context.rupees(paisa);

class LawyerHeader extends StatelessWidget {
  const LawyerHeader(this.lawyer, {this.distanceKm, this.trailing, super.key});

  final Lawyer lawyer;
  final double? distanceKm;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      InitialsAvatar(lawyer.name),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lawyer.name, style: context.text.titleSmall),
            Text(
              lawyerSubtitle(context, lawyer, distanceKm),
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

class LawyerCard extends StatelessWidget {
  const LawyerCard(this.item, {super.key});

  final RankedLawyer item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lawyer = item.lawyer;
    return HaqCard.column(
      onTap: () => context.push('/lawyers/${lawyer.id}'),
      children: [
        LawyerHeader(
          lawyer,
          distanceKm: item.distanceKm,
          trailing: lawyer.takesFreeCases
              ? Pill(l.freeCases)
              : Pill(feeText(context, lawyer.feePaisa), tone: PillTone.gold),
        ),
        Text(
          [
            l.yearsExperience(lawyer.experienceYears),
            if (lawyer.languages.isNotEmpty)
              lawyer.languages
                  .map((code) => spokenLanguages[code] ?? code)
                  .join(', '),
            if (!lawyer.available) l.notAvailable,
          ].join(' · '),
          style: context.text.bodySmall?.copyWith(color: context.haq.ink),
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: ActionButton(
                l.sendRequest,
                onPressed: lawyer.available
                    ? () async => context.push('/lawyers/${lawyer.id}/request')
                    : null,
              ),
            ),
            ActionButton(
              l.profile,
              tone: ActionTone.soft,
              expand: false,
              onPressed: () async => context.push('/lawyers/${lawyer.id}'),
            ),
          ],
        ),
      ],
    );
  }
}
