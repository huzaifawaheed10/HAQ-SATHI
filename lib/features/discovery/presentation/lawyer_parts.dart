import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/mid_dot.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../lawyer_profile/presentation/free_consultation.dart';
import '../domain/lawyer_directory.dart';
import '../domain/lawyer_search.dart';

/// The areas that the design names, by their English names.
const popularAreas = ['criminal', 'family', 'property', 'labour'];

/// [areas] with the popular ones in front.
List<PracticeCategory> popularFirst(List<PracticeCategory> areas) {
  bool popular(PracticeCategory area) =>
      popularAreas.contains(area.nameEn.toLowerCase());
  return [
    for (final name in popularAreas)
      ...areas.where((area) => area.nameEn.toLowerCase() == name),
    ...areas.where((area) => !popular(area)),
  ];
}

/// The page of a lawyer.
String lawyerPath(String id) =>
    '$lawyerDirectoryPath/${Uri.encodeComponent(id)}';

/// The request to a lawyer. The name goes along as plain text, so that the
/// page can show it at once.
String lawyerRequestPath(DirectoryLawyer lawyer) {
  final name = lawyer.name?.trim() ?? '';
  return '${lawyerPath(lawyer.id)}/request'
      '${name.isEmpty ? '' : '?lawyer=${Uri.encodeQueryComponent(name)}'}';
}

String lawyerName(BuildContext context, DirectoryLawyer lawyer) {
  final name = lawyer.name?.trim() ?? '';
  return name.isEmpty ? AppLocalizations.of(context).directoryUnnamed : name;
}

final _title = RegExp(
  r'^(adv\.?|advocate|ایڈووکیٹ)\s+(?=\S)',
  caseSensitive: false,
);

/// "Tariq Mahmood" for "Adv. Tariq Mahmood".
String withoutTitle(String name) => name.replaceFirst(_title, '');

/// "Rs. 1,500", in whole rupees.
String rupees(BuildContext context, int paisa) => AppLocalizations.of(context)
    .portfolioFeeValue(NumberFormat.decimalPattern('en').format(paisa ~/ 100));

/// What a lawyer asks for a first talk, or that they take free cases.
String feeLabel(BuildContext context, DirectoryLawyer lawyer) => lawyer.proBono
    ? AppLocalizations.of(context).freeCases
    : lawyer.feePaisa == 0
    ? freeConsultationLabel(isUrduContext(context))
    : rupees(context, lawyer.feePaisa);

String languageLabel(AppLocalizations text, String code) => switch (code) {
  'en' => text.directoryEnglish,
  'ur' => text.directoryUrdu,
  'ps' => text.directoryPashto,
  _ => code,
};

/// The areas of a lawyer, two at most and the [first] one in front.
String areasLabel(
  BuildContext context,
  DirectoryLawyer lawyer, {
  int? first,
  int most = 2,
}) {
  final language = Localizations.localeOf(context).languageCode;
  return ([
    ...lawyer.categories.where((area) => area.id == first),
    ...lawyer.categories.where((area) => area.id != first),
  ].take(most)).map((area) => area.label(language)).join(' & ');
}

/// "1.2 km", or "about 3 km" to the centre of the lawyer's city. Null while
/// the way is not known.
String? distanceLabel(AppLocalizations text, FoundLawyer found) {
  final kilometres = found.kilometres;
  if (kilometres == null) return null;
  if (!found.fromOffice) {
    return text.distanceAbout('${kilometres < 1 ? 1 : kilometres.round()}');
  }
  return text.distanceKm(
    kilometres < 9.95 ? kilometres.toStringAsFixed(1) : '${kilometres.round()}',
  );
}

/// What a filter keeps, in a few words such as "Criminal · 10 km". Empty when
/// nothing is chosen.
String filtersLabel(
  BuildContext context,
  LawyerFilters filters,
  List<PracticeCategory> categories,
) {
  final text = AppLocalizations.of(context);
  final language = Localizations.localeOf(context).languageCode;
  return [
    for (final area in categories)
      if (area.id == filters.categoryId) area.label(language),
    if (filters.maximumKm case final km?) text.distanceKm('$km'),
    for (final range in ExperienceRange.values)
      if (filters.experienceMask & range.bit != 0) experienceLabel(text, range),
    if (filters.maximumFeePaisa case final fee?)
      text.filterFeeUpTo(NumberFormat.decimalPattern('en').format(fee ~/ 100)),
    if (filters.minimumRating case final rating?)
      text.filterRatingFrom('$rating'),
    for (final one in DirectoryLanguage.values)
      if (filters.languageMask & one.bit != 0) languageLabel(text, one.code),
    if (filters.freeOnly) text.freeCases,
    if (!filters.availableOnly) text.filterAlsoBusy,
  ].join(midDot);
}

String experienceLabel(AppLocalizations text, ExperienceRange range) =>
    switch (range) {
      ExperienceRange.underOne => text.directoryExperienceUnderOne,
      ExperienceRange.oneToFour => text.directoryExperienceOneToFour,
      ExperienceRange.fiveToNine => text.directoryExperienceFiveToNine,
      ExperienceRange.tenToFourteen => text.directoryExperienceTenToFourteen,
      ExperienceRange.fifteenToNineteen =>
        text.directoryExperienceFifteenToNineteen,
      ExperienceRange.twentyPlus => text.directoryExperienceTwentyPlus,
    };

/// A star, the average and the number of ratings, or that there are none.
class RatingLine extends StatelessWidget {
  const RatingLine(this.lawyer, {super.key});
  final DirectoryLawyer lawyer;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodySmall!
        .apply(fontSizeDelta: -.5);
    final p = HaqPalette.of(context);
    final average = lawyer.ratingAverage;
    if (average == null) {
      return Text(text.ratingNone, style: style.copyWith(color: p.mute));
    }
    final number = average.toStringAsFixed(1);
    return Semantics(
      label: text.ratingSpoken(number, lawyer.ratingCount),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Icon(HaqIcons.star, size: 17, color: p.star),
            Text.rich(
              TextSpan(
                text: number,
                style: TextStyle(fontWeight: FontWeight.w700, color: p.ink),
                children: [
                  TextSpan(
                    text: ' (${lawyer.ratingCount})',
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      color: p.mute,
                    ),
                  ),
                ],
              ),
              style: style,
              textDirection: TextDirection.ltr,
            ),
          ],
        ),
      ),
    );
  }
}

/// A lawyer in the list, with the three things a citizen can do.
class LawyerCard extends ConsumerWidget {
  const LawyerCard(this.found, {super.key, this.categoryId});
  final FoundLawyer found;

  /// The area that was asked for. It is named first.
  final int? categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final lawyer = found.lawyer;
    final distance = distanceLabel(text, found);
    final years = text.yearsExperience(lawyer.experienceYears);
    final where = [
      areasLabel(context, lawyer, first: categoryId),
      if (lawyer.city?.trim().isNotEmpty ?? false)
        cityLabel(lawyer.city!, urdu: ur),
    ].where((part) => part.isNotEmpty).join(midDot);
    final more = [
      if (distance != null) years,
      if (lawyer.languages.isNotEmpty)
        lawyer.languages
            .map((code) => languageLabel(text, code))
            .join(ur ? '، ' : ', '),
      ...lawyer.courts,
    ].join(midDot);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HaqPlate(
          name: lawyerName(context, lawyer),
          line: where.isEmpty ? null : where,
        ),
        const SizedBox(height: 9),
        BesideOrBelow(
          start: Text(
            distance == null ? years : text.distanceAway(distance),
            style: texts.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
          ),
          end: lawyer.available
              ? HaqChip(
                  feeLabel(context, lawyer),
                  tone: lawyer.proBono || lawyer.feePaisa == 0
                      ? HaqTone.mint
                      : HaqTone.gold,
                )
              : HaqChip(text.portfolioNotAvailable, tone: HaqTone.plain),
        ),
        if (more.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(more, style: texts.bodyMedium!.copyWith(color: p.mute)),
          ),
        const SizedBox(height: 9),
        LayoutBuilder(
          builder: (context, box) {
            ButtonStyle beside([Color? ink]) =>
                haqKey(
                  context,
                  kind: KeyKind.quiet,
                  size: KeySize.row,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ).copyWith(
                  textStyle: WidgetStatePropertyAll(
                    keyLetters(context, KeySize.medium),
                  ),
                  foregroundColor: ink == null
                      ? null
                      : WidgetStatePropertyAll(ink),
                );
            final send = FilledButton(
              style: haqKey(context, size: KeySize.row),
              onPressed: lawyer.available
                  ? () => context.push(lawyerRequestPath(lawyer))
                  : null,
              child: Text(text.lawyerSendRequest, textAlign: TextAlign.center),
            );
            final profile = OutlinedButton(
              style: beside(),
              onPressed: () => context.push(lawyerPath(lawyer.id)),
              child: Text(text.portfolioOpen),
            );
            final report = OutlinedButton(
              style: beside(p.mute),
              onPressed: () => context.push('${lawyerPath(lawyer.id)}/report'),
              child: Text(text.lawyerReport),
            );
            // Large text needs a second row.
            if (box.maxWidth < MediaQuery.textScalerOf(context).scale(290)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  send,
                  EqualColumns(below: 12, children: [profile, report]),
                ],
              );
            }
            return Row(
              spacing: 10,
              children: [
                Expanded(child: send),
                profile,
                report,
              ],
            );
          },
        ),
        // The thickness of the buttons.
        const SizedBox(height: 5),
      ],
    );
  }
}

/// The cities of the list, from A to Z. The answer is the English name, '' for
/// all cities, or null when nothing was chosen.
Future<String?> chooseCityFrom(
  BuildContext context, {
  bool allCities = false,
  String chosen = '',
}) {
  final text = AppLocalizations.of(context);
  final ur = isUrduContext(context);
  final p = HaqPalette.of(context);
  final current = cityNamed(chosen)?.en ?? chosen;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SafeArea(
      child: FractionallySizedBox(
        heightFactor: .8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: sheetMargins.copyWith(bottom: 8),
              child: Text(
                text.nearbyChooseCity,
                style: Theme.of(sheet).textTheme.titleMedium,
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final (stored, label) in [
                    if (allCities) ('', text.nearbyAllCities),
                    for (final city in cities)
                      (city.en, ur ? city.ur : city.en),
                  ])
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      title: Text(label),
                      selected: stored == current,
                      trailing: stored == current
                          ? Icon(HaqIcons.tick, size: 20, color: p.green)
                          : null,
                      onTap: () => Navigator.of(sheet).pop(stored),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
