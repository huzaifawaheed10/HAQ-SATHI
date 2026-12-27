import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../discovery/presentation/discovery_style.dart' show DiscoveryStyle;
import '../domain/lawyer_profile.dart';
import 'free_consultation.dart';

/// Read-only profile (Screen 06): only confirmed values and reported metrics.
/// Contacts and the office pin are shown only in the edit form.
class LawyerProfileSummary extends StatelessWidget {
  const LawyerProfileSummary({super.key, required this.profile});

  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final ur = locale.languageCode == 'ur';
    final palette = HaqPalette.of(context);
    final name = profile.displayName?.trim();
    final title = Theme.of(context).textTheme.titleSmall;
    final notSet = ur ? 'درج نہیں' : 'Not set';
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
    Widget metric(String label, String value, {Color? color}) => Expanded(
      child: EntryCard(
        child: Column(
          children: [
            Text(
              value,
              style: title?.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
    final tags = [
      ...profile.courts,
      for (final area in profile.chosenPracticeAreas)
        ur ? area.urdu : area.english,
    ];
    final amount = NumberFormat.decimalPattern(locale.toString())
        .format(profile.consultationFeePaisa / 100);
    final highlights = [
      for (final line in (profile.caseHighlights ?? '').split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final address = profile.officeAddress?.trim();
    final hours = profile.officeHours?.trim();
    final hoursRtl =
        hours != null && RegExp(r'[\u0600-\u06ff]').hasMatch(hours);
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
                    // Each in its own order: digits after an Urdu name
                    // would be drawn back to front, in English too.
                    Text(
                      '${isolated(profile.barCouncil)} · ${isolated(profile.verifiedLicense)}',
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 8,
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
              profile.consultationFeePaisa == 0
                  ? freeConsultationLabel(ur)
                  : ur
                  ? '$amount روپے'
                  : 'Rs $amount',
              color: palette.green,
            ),
          ],
        ),
        if (tags.isNotEmpty)
          section(
            ur ? 'عدالتیں اور شعبہ ہائے قانون' : 'Courts & Practice Areas',
            [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [for (final tag in tags) Chip(label: Text(tag))],
              ),
            ],
          ),
        section(ur ? 'چیمبر اور دفتری اوقات' : 'Chamber & Office Hours', [
          Text(
            address == null || address.isEmpty
                ? notSet
                : isolatedLines(address),
          ),
          Text(
            hours == null || hours.isEmpty ? notSet : hours,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: palette.green, fontWeight: FontWeight.w600),
            textDirection: hoursRtl ? TextDirection.rtl : TextDirection.ltr,
          ),
        ]),
        if (highlights.isNotEmpty)
          section(ur ? 'اہم مقدمات' : 'Case highlights', [
            for (final line in highlights)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•'),
                    const SizedBox(width: 8),
                    Expanded(child: Text(isolated(line))),
                  ],
                ),
              ),
          ]),
      ],
    );
  }
}
