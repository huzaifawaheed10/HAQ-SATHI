import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/citizen_navigation.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart' show isUrduContext;
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/platform/external_app.dart';
import '../../../core/text/mid_dot.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../safety/domain/safety.dart';
import '../../safety/presentation/safety_buttons.dart';
import '../domain/lawyer_directory.dart';
import '../domain/lawyer_search.dart';
import 'lawyer_directory_provider.dart';
import 'lawyer_parts.dart';
import 'lawyer_search_controller.dart';
import 'open_request.dart';

/// S17 Advocate Profile.
class LawyerPortfolioScreen extends ConsumerWidget {
  const LawyerPortfolioScreen({super.key, required this.lawyerId});
  final String lawyerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    final text = AppLocalizations.of(context);
    final provider = lawyerPortfolioProvider((
      owner: owner,
      lawyerId: lawyerId,
    ));
    final state = ref.watch(provider);
    final portfolio = state.isLoading || state.hasError ? null : state.value;
    final lawyer = portfolio?.summary;
    final city = lawyer?.city?.trim() ?? '';
    final work = [
      if (lawyer != null) areasLabel(context, lawyer, most: 1),
      if (city.isNotEmpty) cityLabel(city, urdu: isUrduContext(context)),
    ].where((part) => part.isNotEmpty).join(midDot);
    return EntryPage(
      title: text.portfolioTitle,
      head: lawyer == null
          ? const PageHead(scene: HeadScene.khyber)
          : PageHead(
              scene: HeadScene.khyber,
              titleSize: 23,
              sheetAt: 196,
              wide: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: pageMargin(context) + 8,
                ),
                child: HaqPlate.large(
                  name: lawyerName(context, lawyer),
                  line: work.isEmpty ? null : work,
                ),
              ),
              overlap: 28,
            ),
      long: portfolio != null,
      // Only lawyers whose licence an administrator approved can be found.
      chip: portfolio == null ? null : HaqChip(text.portfolioVerified),
      action: portfolio == null
          ? null
          : HaqMenu([
              HaqMenuItem(
                HaqIcons.block,
                text.block,
                () => blockPerson(
                  context,
                  ref,
                  LawyerTarget(lawyerId),
                  onDone: () => context.go(lawyerDirectoryPath),
                ),
                danger: true,
              ),
            ]),
      bottomNavigationBar: const CitizenNavigation(),
      children: state.isLoading
          ? [const LinearProgressIndicator(), Text(text.portfolioLoading)]
          : state.hasError
          ? [
              Text(text.portfolioError),
              OutlinedButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(text.retry),
              ),
            ]
          : portfolio == null
          ? [Text(text.portfolioUnavailable)]
          : _details(context, ref, owner, portfolio),
    );
  }

  List<Widget> _details(
    BuildContext context,
    WidgetRef ref,
    String owner,
    LawyerPortfolio portfolio,
  ) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final lawyer = portfolio.summary;
    final found = searchLawyers(
      [lawyer],
      const LawyerFilters(availableOnly: false),
      from: ref.watch(lawyerSearchProvider).place,
    ).single;
    final areas = [
      for (final area in lawyer.categories) area.label(ur ? 'ur' : 'en'),
    ];
    final courtsAndLanguages = [
      ...lawyer.courts,
      for (final code in lawyer.languages) languageLabel(text, code),
    ];
    final highlights = [
      for (final line in (portfolio.caseHighlights ?? '').split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    String written(String? value) => value?.trim() ?? '';
    final education = written(portfolio.education);
    final address = written(portfolio.officeAddress);
    final hours = written(portfolio.officeHours);
    final directions = portfolio.directionsUri;
    final hasRequest =
        ref
            .watch(openRequestProvider((owner: owner, lawyerId: lawyer.id)))
            .value ??
        false;

    Widget chips(List<String> labels) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (final label in labels) HaqChip(label)],
    );
    final distance = distanceLabel(text, found);

    return [
      // With large letters the distance goes below the labels.
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HaqChip(
                lawyer.available
                    ? text.portfolioAvailable
                    : text.portfolioNotAvailable,
                tone: lawyer.available ? HaqTone.mint : HaqTone.plain,
              ),
              if (lawyer.proBono)
                HaqChip(text.directoryProBono, tone: HaqTone.gold),
            ],
          ),
          if (distance != null)
            Text(
              distance,
              style: Theme.of(context).textTheme.bodyMedium!
                  .copyWith(fontWeight: FontWeight.w600),
            ),
        ],
      ),
      HaqNumbers([
        HaqMetric(
          value: text.yearsShort(lawyer.experienceYears),
          label: text.portfolioExperienceLabel,
        ),
        HaqMetric(value: '${lawyer.casesHandled}', label: text.portfolioCases),
        HaqMetric(
          value: lawyer.feePaisa == 0
              ? text.feeFree
              : rupees(context, lawyer.feePaisa),
          label: text.portfolioConsultationLabel,
        ),
      ]),
      const HaqLine(),
      if (written(portfolio.bio) case final bio when bio.isNotEmpty)
        HaqSection(title: text.portfolioAbout, gap: 6, child: _Written(bio)),
      if (areas.isNotEmpty)
        HaqSection(title: text.portfolioAreas, child: chips(areas)),
      if (courtsAndLanguages.isNotEmpty)
        HaqSection(
          title: text.portfolioCourtsLanguages,
          child: chips(courtsAndLanguages),
        ),
      if (education.isNotEmpty)
        HaqSection(
          title: text.portfolioEducation,
          gap: 6,
          child: _Written(education),
        ),
      if (highlights.isNotEmpty)
        HaqSection(
          title: text.portfolioHighlights,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 9,
            children: [
              for (final line in highlights)
                _Written(line, point: highlights.length > 1),
            ],
          ),
        ),
      if (address.isNotEmpty || hours.isNotEmpty || directions != null)
        HaqSection(
          title: text.portfolioOffice,
          gap: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (address.isNotEmpty) _Written(address, selectable: true),
              if (hours.isNotEmpty) _Written(hours),
              if (directions != null) ...[
                const SizedBox(height: 9),
                OutlinedButton.icon(
                  onPressed: () => _open(context, ref, directions),
                  icon: const Icon(HaqIcons.pin),
                  label: Text(text.portfolioDirections),
                ),
              ],
            ],
          ),
        ),
      HaqNote(text.portfolioPhonePrivacy),
      _Actions(
        main: hasRequest
            ? FilledButton(
                style: haqKey(context, kind: KeyKind.main, size: KeySize.large),
                onPressed: () => context.go(citizenHistoryPath),
                child: Text(text.requestView, textAlign: TextAlign.center),
              )
            : FilledButton(
                style: haqKey(context, kind: KeyKind.main, size: KeySize.large),
                onPressed: lawyer.available
                    ? () => context.push(lawyerRequestPath(lawyer))
                    : null,
                child: Text(
                  text.lawyerSendRequest,
                  textAlign: TextAlign.center,
                ),
              ),
        beside: OutlinedButton(
          style: haqKey(
            context,
            kind: KeyKind.quiet,
            size: KeySize.large,
            padding: const EdgeInsets.symmetric(horizontal: 22),
          ),
          onPressed: () => context.push('${lawyerPath(lawyer.id)}/report'),
          child: Text(text.lawyerReport),
        ),
      ),
    ];
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    Uri directions,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final problem = AppLocalizations.of(context).portfolioDirectionsError;
    var opened = false;
    try {
      opened = await ref.read(externalAppProvider)(directions);
    } catch (_) {
      // No map app; said below.
    }
    if (!opened) messenger.showSnackBar(SnackBar(content: Text(problem)));
  }
}

/// The main button of the page and a small one at its end, or below it with
/// large letters.
class _Actions extends StatelessWidget {
  const _Actions({required this.main, required this.beside});
  final Widget main;
  final Widget beside;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(16) > 21
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 15,
          children: [main, beside],
        )
      : Row(
          spacing: 10,
          children: [
            Expanded(child: main),
            beside,
          ],
        );
}

/// What a lawyer wrote, in English or in Urdu whatever the app language is.
class _Written extends StatelessWidget {
  const _Written(this.value, {this.point = false, this.selectable = false});
  final String value;

  /// One of several lines.
  final bool point;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final style = Theme.of(context).textTheme.bodyMedium!
        .copyWith(color: point ? p.ink : p.inkSoft);
    final direction = Bidi.detectRtlDirectionality(value)
        ? TextDirection.rtl
        : TextDirection.ltr;
    if (selectable) {
      return SelectableText(value, style: style, textDirection: direction);
    }
    final text = Text(
      value,
      style: style,
      textDirection: direction,
      textAlign: TextAlign.start,
    );
    if (!point) return text;
    return HaqBullet(text, style: style);
  }
}
