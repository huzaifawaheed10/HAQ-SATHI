import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'lawyer_directory_provider.dart';
import 'lawyer_parts.dart';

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
  /// whether the lawyer takes free cases.
  final bool showCity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(
      lawyerPortfolioProvider((owner: owner, lawyerId: lawyerId)),
    );
    final lawyer = state.value?.summary;
    final name = _firstNonEmpty(lawyer?.name, fallbackName);
    final waiting = lawyer == null && name == null;
    if (waiting && !state.isLoading) return const SizedBox.shrink();
    final city = lawyer?.city?.trim() ?? '';
    final details = <String>[
      if (lawyer != null) areasLabel(context, lawyer),
      if (lawyer != null && showCity && city.isNotEmpty)
        cityLabel(city, urdu: isUrduContext(context)),
      if (lawyer != null && !showCity && lawyer.proBono) text.freeCases,
    ].where((part) => part.isNotEmpty).toList();
    final texts = Theme.of(context).textTheme;
    return EntryCard(
      child: Row(
        children: [
          HaqInitials(name),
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
                  Text(name ?? text.directoryUnnamed, style: texts.titleSmall),
                if (details.isNotEmpty)
                  Text(
                    details.join(' · '),
                    style: texts.bodySmall!.copyWith(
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

/// "What happens next", in numbered steps.
class NextStepsCard extends StatelessWidget {
  const NextStepsCard(this.steps, {super.key});
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall!;
    return EntryCard(
      title: AppLocalizations.of(context).nextSteps,
      child: Column(
        spacing: 6,
        children: [
          for (final (index, step) in steps.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  '${index + 1}',
                  style: style.copyWith(
                    color: HaqPalette.of(context).green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Expanded(child: Text(step, style: style)),
              ],
            ),
        ],
      ),
    );
  }
}
