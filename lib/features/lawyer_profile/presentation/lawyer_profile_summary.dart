import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_page.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../discovery/presentation/discovery_style.dart' show DiscoveryStyle;
import '../domain/lawyer_profile.dart';

/// Screen 06 displays the last confirmed profile, including only reported metrics.
class LawyerProfileSummary extends StatelessWidget {
  const LawyerProfileSummary({super.key, required this.profile});

  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final ur = locale.languageCode == 'ur';
    final name = profile.displayName?.trim();
    final title = Theme.of(context).textTheme.titleSmall;
    Widget section(String label, List<Widget> children) => EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: title),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
    Widget metric(String label, String value) => Expanded(
      child: EntryCard(
        child: Column(
          children: [
            Text(value, style: title, textAlign: TextAlign.center),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
    final tags = [
      ...profile.courts,
      for (final area in profile.practiceAreas)
        if (profile.practiceAreaIds.contains(area.id))
          ur ? area.urdu : area.english,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        EntryCard(
          child: Row(
            children: [
              DiscoveryStyle.initials(context, name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name == null || name.isEmpty
                          ? text.directoryUnnamed
                          : name,
                      style: title,
                    ),
                    Text('${profile.barCouncil} · ${profile.verifiedLicense}'),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        DiscoveryStyle.badge(
                          context,
                          profile.available
                              ? text.portfolioAvailable
                              : text.portfolioNotAvailable,
                        ),
                        if (profile.acceptsProBono)
                          DiscoveryStyle.badge(context, text.directoryProBono),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            metric(
              text.portfolioExperienceLabel,
              text.portfolioYearsValue(profile.experienceYears),
            ),
            const SizedBox(width: 8),
            metric(
              text.portfolioConsultationLabel,
              text.portfolioFeeValue(
                NumberFormat.decimalPattern(locale.toString())
                    .format(profile.consultationFeePaisa / 100),
              ),
            ),
          ],
        ),
        if (tags.isNotEmpty)
          section(
            ur ? 'عدالتیں اور شعبہ ہائے قانون' : 'Courts & practice areas',
            [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [for (final tag in tags) Chip(label: Text(tag))],
              ),
            ],
          ),
        if ((profile.officeAddress?.isNotEmpty ?? false) ||
            (profile.officeHours?.isNotEmpty ?? false))
          section(ur ? 'چیمبر اور دفتری اوقات' : 'Chamber & office hours', [
            if (profile.officeAddress?.isNotEmpty ?? false)
              Text(profile.officeAddress!),
            if (profile.officeHours?.isNotEmpty ?? false)
              Text(
                profile.officeHours!,
                textDirection:
                    RegExp(r'[\u0600-\u06ff]').hasMatch(profile.officeHours!)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
              ),
          ]),
        if (profile.caseHighlights?.isNotEmpty ?? false)
          section(ur ? 'اہم مقدمات' : 'Case highlights', [
            Text(profile.caseHighlights!),
          ]),
      ],
    );
  }
}
