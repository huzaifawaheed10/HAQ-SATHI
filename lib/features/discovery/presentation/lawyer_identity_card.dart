import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/places/cities.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'discovery_style.dart';
import 'lawyer_directory_provider.dart';

/// The lawyer a request or report is about (design frames S18 and S20).
///
/// Reads the portfolio that the screen underneath has already loaded, so the
/// normal flow makes no extra backend call. While it loads only
/// [fallbackName] is shown; with no name to show, the card shows a progress
/// line while loading and is left out if the portfolio cannot be read.
class LawyerIdentityCard extends ConsumerWidget {
  const LawyerIdentityCard({
    super.key,
    required this.owner,
    required this.lawyerId,
    this.fallbackName,
    this.showCity = false,
  });

  final String owner;
  final String lawyerId;

  /// Public display name passed with the route, if any.
  final String? fallbackName;

  /// Report Lawyer (S20) shows the city; Send Request (S18) shows instead
  /// whether the lawyer accepts free cases.
  final bool showCity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final state = ref.watch(
      lawyerPortfolioProvider((owner: owner, lawyerId: lawyerId)),
    );
    final lawyer = state.value?.summary;
    final name = _firstNonEmpty(lawyer?.name, fallbackName);
    final waiting = lawyer == null && name == null;
    if (waiting && !state.isLoading) return const SizedBox.shrink();
    final city = lawyer?.city?.trim() ?? '';
    final details = <String>[
      if (lawyer != null)
        for (final category in lawyer.categories.take(2))
          category.label(language),
      if (lawyer != null && showCity && city.isNotEmpty)
        cityLabel(city, urdu: isUrduContext(context)),
      if (lawyer != null && !showCity && lawyer.proBono) text.directoryProBono,
    ];
    final theme = Theme.of(context);
    return EntryCard(
      child: Row(
        children: [
          DiscoveryStyle.initials(context, name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (waiting)
                  const SizedBox(
                    width: 120,
                    child: LinearProgressIndicator(semanticsLabel: 'Loading'),
                  )
                else
                  Text(
                    name ?? text.directoryUnnamed,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: 'PlusJakartaSans',
                      fontFamilyFallback: const ['NotoNastaliqUrdu'],
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (details.isNotEmpty)
                  Text(
                    details.join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: HaqPalette.of(context).mute,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String? _firstNonEmpty(String? first, String? second) {
  for (final value in [first, second]) {
    final trimmed = value?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
  }
  return null;
}

/// The number in front of a "What happens next" step.
class StepNumber extends StatelessWidget {
  const StepNumber(this.number, {super.key});
  final int number;

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: DiscoveryStyle.mint(context),
      shape: BoxShape.circle,
    ),
    child: Text(
      '$number',
      style: TextStyle(
        color: DiscoveryStyle.green(context),
        fontSize: 12,
        fontWeight: FontWeight.w700,
        // The higher Urdu line would push the number out of the middle.
        height: 1,
      ),
    ),
  );
}

/// Numbered "What happens next" steps (design frames S18 and S20). Steps in
/// [notConnected] follow the others with the shared "Not connected yet" note,
/// because the app cannot do them yet.
class NextStepsCard extends StatelessWidget {
  const NextStepsCard({
    super.key,
    required this.title,
    required this.steps,
    this.notConnected = const [],
  });

  final String title;
  final List<String> steps;
  final List<String> notConnected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <(String, bool)>[
      for (final step in steps) (step, false),
      for (final step in notConnected) (step, true),
    ];
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontFamily: 'PlusJakartaSans',
              fontFamilyFallback: const ['NotoNastaliqUrdu'],
              fontWeight: FontWeight.w700,
            ),
          ),
          for (final (index, row) in rows.indexed) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StepNumber(index + 1),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.$1),
                      if (row.$2) const HaqNotConnectedNote(),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
