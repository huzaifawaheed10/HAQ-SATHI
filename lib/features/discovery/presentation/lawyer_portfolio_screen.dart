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
    return EntryPage(
      title: text.portfolioTitle,
      // Only lawyers whose licence an administrator approved can be found.
      chip: portfolio == null ? null : HaqChip(text.portfolioVerified),
      action: portfolio == null
          ? null
          : HaqMenu([
              HaqMenuItem(
                Icons.block,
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
      gap: 10,
      children: state.isLoading
          ? [const LinearProgressIndicator(), Text(text.portfolioLoading)]
          : state.hasError
          ? [
              EntryCard(child: Text(text.portfolioError)),
              OutlinedButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(text.retry),
              ),
            ]
          : portfolio == null
          ? [EntryCard(child: Text(text.portfolioUnavailable))]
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
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final lawyer = portfolio.summary;
    final city = lawyer.city?.trim() ?? '';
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
    Widget heading(String label) => Text(label, style: texts.titleSmall);

    return [
      Row(
        children: [
          HaqInitials(lawyer.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lawyerName(context, lawyer),
                  style: texts.titleSmall!.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  [
                    areasLabel(context, lawyer, most: 1),
                    if (city.isNotEmpty) cityLabel(city, urdu: ur),
                    ?distanceLabel(text, found),
                  ].where((part) => part.isNotEmpty).join(' · '),
                  style: texts.bodySmall!.copyWith(color: p.mute),
                ),
              ],
            ),
          ),
        ],
      ),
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
          if (lawyer.proBono) HaqChip(text.directoryProBono),
        ],
      ),
      HaqRow([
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
      if (written(portfolio.bio) case final bio when bio.isNotEmpty)
        EntryCard(title: text.portfolioAbout, child: _Written(bio)),
      if (areas.isNotEmpty ||
          courtsAndLanguages.isNotEmpty ||
          education.isNotEmpty)
        EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (areas.isNotEmpty) ...[
                heading(text.portfolioAreas),
                chips(areas),
              ],
              if (courtsAndLanguages.isNotEmpty) ...[
                heading(text.portfolioCourtsLanguages),
                chips(courtsAndLanguages),
              ],
              if (education.isNotEmpty) ...[
                heading(text.portfolioEducation),
                _Written(education),
              ],
            ],
          ),
        ),
      if (highlights.isNotEmpty)
        EntryCard(
          title: text.portfolioHighlights,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in highlights)
                _Written(line, point: highlights.length > 1),
            ],
          ),
        ),
      if (address.isNotEmpty || hours.isNotEmpty || directions != null)
        EntryCard(
          title: text.portfolioOffice,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (address.isNotEmpty) _Written(address, selectable: true),
              if (hours.isNotEmpty) _Written(hours),
              if (directions != null) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => _open(context, ref, directions),
                  child: Text(text.portfolioDirections),
                ),
              ],
            ],
          ),
        ),
      HaqNote(text.portfolioPhonePrivacy),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: hasRequest
                ? FilledButton(
                    onPressed: () => context.go(citizenHistoryPath),
                    child: Text(text.requestView, textAlign: TextAlign.center),
                  )
                : FilledButton(
                    onPressed: lawyer.available
                        ? () => context.push(lawyerRequestPath(lawyer))
                        : null,
                    child: Text(
                      text.lawyerSendRequest,
                      textAlign: TextAlign.center,
                    ),
                  ),
          ),
          Expanded(
            child: OutlinedButton(
              onPressed: () => context.push('${lawyerPath(lawyer.id)}/report'),
              child: Text(text.lawyerReport),
            ),
          ),
        ],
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

/// What a lawyer wrote, in English or in Urdu whatever the app language is.
class _Written extends StatelessWidget {
  const _Written(this.value, {this.point = false, this.selectable = false});
  final String value;

  /// One of several lines.
  final bool point;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall!
        .copyWith(color: HaqPalette.of(context).mute);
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Text('•  ', style: style)),
        Expanded(child: text),
      ],
    );
  }
}
