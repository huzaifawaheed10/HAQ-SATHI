import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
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
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final name = profile.displayName?.trim();
    return Row(
      children: [
        HaqInitials(name),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name == null || name.isEmpty ? text.directoryUnnamed : name,
                style: texts.titleSmall,
              ),
              // Each in its own order: digits after an Urdu name would be
              // drawn back to front, in English too.
              Text(
                '${isolated(profile.barCouncil)} · '
                '${isolated(profile.verifiedLicense)}',
                style: texts.bodySmall!.copyWith(
                  color: HaqPalette.of(context).mute,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  HaqChip(
                    profile.available
                        ? text.portfolioAvailable
                        : text.portfolioNotAvailable,
                    tone: profile.available ? HaqTone.mint : HaqTone.plain,
                    square: true,
                  ),
                  if (profile.acceptsProBono)
                    HaqChip(text.proBono, tone: HaqTone.gold, square: true),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The cards of Screen 06 above its button, with only what is saved. Contacts
/// and the office pin are shown only while editing.
class LawyerProfileSummary extends StatelessWidget {
  const LawyerProfileSummary({super.key, required this.profile});
  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    final p = HaqPalette.of(context);
    final small = Theme.of(context).textTheme.bodySmall!;
    final areas = [
      for (final area in profile.chosenPracticeAreas)
        ur ? area.urdu : area.english,
    ];
    final notSet = ur ? 'درج نہیں' : 'Not set';
    final address = profile.officeAddress?.trim() ?? '';
    final hours = _lines(profile.officeHours);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        EntryCard(child: LawyerIdentity(profile: profile)),
        HaqRow([
          HaqMetric(
            corner: 12,
            value: text.yearsShort(profile.experienceYears),
            label: text.portfolioExperienceLabel,
          ),
          HaqMetric(
            corner: 12,
            value: '${profile.casesHandled}',
            label: text.profileCases,
          ),
          HaqMetric(
            corner: 12,
            value: profile.consultationFeePaisa == 0
                ? text.feeFree
                : rupees(context, profile.consultationFeePaisa),
            label: text.profileFee,
            color: p.green,
          ),
        ]),
        EntryCard(
          title: text.profileCourtsAreas,
          plain: true,
          child: profile.courts.isEmpty && areas.isEmpty
              ? Text(notSet, style: small)
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final court in profile.courts)
                      HaqChip(
                        isolated(court),
                        tone: HaqTone.court,
                        square: true,
                      ),
                    for (final area in areas) HaqChip(area, square: true),
                  ],
                ),
        ),
        EntryCard(
          title: text.profileChamber,
          plain: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Text(
                address.isEmpty ? notSet : isolatedLines(address),
                style: small.copyWith(color: p.mute),
              ),
              Text(
                hours.isEmpty ? notSet : hours.first,
                style: small.copyWith(
                  color: p.green,
                  fontWeight: FontWeight.w600,
                ),
                textDirection: hours.isEmpty ? null : _direction(hours.first),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The cards of Screen 06 under its button.
class LawyerProfileMore extends StatelessWidget {
  const LawyerProfileMore({super.key, required this.profile});
  final LawyerProfile profile;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final highlights = _lines(profile.caseHighlights);
    // "Mon to Sat: 10 am to 5 pm" is a row. "09:00-15:00" is not.
    final days = [
      for (final line in _lines(profile.officeHours))
        if (RegExp(r'^([^:]+):\s+(.+)$').firstMatch(line) case final day?)
          (day.group(1)!, day.group(2)!),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (highlights.isNotEmpty)
          EntryCard(
            title: text.portfolioHighlights,
            child: HaqBullets([for (final line in highlights) isolated(line)]),
          ),
        if (days.isNotEmpty)
          EntryCard(
            title: text.profileOfficeHours,
            child: Column(
              spacing: 6,
              children: [
                for (final (day, time) in days)
                  HaqFact(isolated(day), isolated(time)),
              ],
            ),
          ),
      ],
    );
  }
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
