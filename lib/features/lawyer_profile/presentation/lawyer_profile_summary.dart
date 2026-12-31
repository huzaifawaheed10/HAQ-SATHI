import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../discovery/presentation/lawyer_parts.dart' show rupees;
import '../domain/lawyer_profile.dart';

/// Who the lawyer is, as the bar council and the administrator know them.
class LawyerIdentity extends StatelessWidget {
  const LawyerIdentity({super.key, required this.profile});
  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    final name = profile.displayName?.trim();
    // Each in its own order: digits after an Urdu name would be drawn back to
    // front, in English too.
    final council = isolated(profile.barCouncil);
    final licence = isolated(profile.verifiedLicense);
    return HaqPlate.large(
      name: name == null || name.isEmpty
          ? AppLocalizations.of(context).directoryUnnamed
          : name,
      line: Localizations.localeOf(context).languageCode == 'ur'
          ? '$council، $licence'
          : '$council, $licence',
    );
  }
}

/// Page 06 above its button, with only what is saved. Contacts and the office
/// pin are shown only while editing.
class LawyerProfileSummary extends StatelessWidget {
  const LawyerProfileSummary({super.key, required this.profile});
  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    final style = Theme.of(context).textTheme.bodyMedium!
        .copyWith(color: HaqPalette.of(context).inkSoft);
    final areas = [
      for (final area in profile.chosenPracticeAreas)
        ur ? area.urdu : area.english,
    ];
    final notSet = ur ? 'درج نہیں' : 'Not set';
    final address = profile.officeAddress?.trim() ?? '';
    final hours = _lines(profile.officeHours);
    // "Mon to Sat: 10 am to 5 pm" is a row. "09:00-15:00" is not.
    final days = [
      for (final line in hours)
        if (_day.firstMatch(line) case final day?)
          (day.group(1)!, day.group(2)!),
    ];
    final others = [
      for (final line in hours)
        if (!_day.hasMatch(line)) line,
    ];
    final highlights = _lines(profile.caseHighlights);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 22,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            HaqChip(
              profile.available
                  ? text.portfolioAvailable
                  : text.portfolioNotAvailable,
              tone: profile.available ? HaqTone.mint : HaqTone.plain,
            ),
            if (profile.acceptsProBono)
              HaqChip(text.proBono, tone: HaqTone.gold),
          ],
        ),
        HaqNumbers([
          HaqMetric(
            value: text.yearsShort(profile.experienceYears),
            label: text.portfolioExperienceLabel,
          ),
          HaqMetric(value: '${profile.casesHandled}', label: text.profileCases),
          HaqMetric(
            value: profile.consultationFeePaisa == 0
                ? text.feeFree
                : rupees(context, profile.consultationFeePaisa),
            label: text.profileFee,
          ),
        ]),
        const HaqLine(),
        HaqSection(
          title: text.profileCourtsAreas,
          child: profile.courts.isEmpty && areas.isEmpty
              ? Text(notSet, style: style)
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final court in profile.courts)
                      HaqChip(isolated(court)),
                    for (final area in areas) HaqChip(area),
                  ],
                ),
        ),
        HaqSection(
          title: text.profileChamber,
          gap: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Text(
                address.isEmpty ? notSet : isolatedLines(address),
                style: style,
              ),
              if (hours.isEmpty) Text(notSet, style: style),
              for (final line in others)
                Text(line, style: style, textDirection: _direction(line)),
              if (days.isNotEmpty)
                HaqRows([
                  for (final (day, time) in days)
                    HaqFact(isolated(day), isolated(time)),
                ]),
            ],
          ),
        ),
        if (highlights.isNotEmpty)
          HaqSection(
            title: text.portfolioHighlights,
            child: HaqBullets([for (final line in highlights) isolated(line)]),
          ),
      ],
    );
  }

  static final _day = RegExp(r'^([^:]+):\s+(.+)$');
}

List<String> _lines(String? text) => [
  for (final line in (text ?? '').split('\n'))
    if (line.trim().isNotEmpty) line.trim(),
];

/// Hours are typed once, in either language.
TextDirection _direction(String hours) =>
    RegExp(r'[\u0600-\u06ff]').hasMatch(hours)
    ? TextDirection.rtl
    : TextDirection.ltr;
