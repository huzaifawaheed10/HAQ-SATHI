import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/mid_dot.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'lawyer_directory_provider.dart';
import 'lawyer_parts.dart';

/// The lawyer a request or report is about (design frames S18 and S20), for the
/// field at the top of the page.
///
/// Reads the portfolio that the screen underneath has already loaded, so the
/// normal flow makes no extra backend call. While it loads only [fallbackName]
/// is known; [waiting] tells that not even that is there. All of it is empty if
/// the portfolio cannot be read.
({String? name, String? details, bool waiting}) aboutLawyer(
  BuildContext context,
  WidgetRef ref, {
  required String owner,
  required String lawyerId,

  /// Public display name passed with the route, if any.
  String? fallbackName,

  /// Report Lawyer (S20) shows the city; Send Request (S18) shows instead
  /// whether the lawyer takes free cases.
  bool showCity = false,
}) {
  final text = AppLocalizations.of(context);
  final state = ref.watch(
    lawyerPortfolioProvider((owner: owner, lawyerId: lawyerId)),
  );
  final lawyer = state.value?.summary;
  final name = _firstNonEmpty(lawyer?.name, fallbackName);
  final city = lawyer?.city?.trim() ?? '';
  final details = [
    if (lawyer != null) areasLabel(context, lawyer),
    if (lawyer != null && showCity && city.isNotEmpty)
      cityLabel(city, urdu: isUrduContext(context)),
    if (lawyer != null && !showCity && lawyer.proBono) text.freeCases,
  ].where((part) => part.isNotEmpty).join(midDot);
  return (
    name: name ?? (lawyer == null ? null : text.directoryUnnamed),
    details: details.isEmpty ? null : details,
    waiting: lawyer == null && name == null && state.isLoading,
  );
}

/// In place of the name while it is read.
class LawyerWaiting extends StatelessWidget {
  const LawyerWaiting({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 12),
    child: SizedBox(
      width: 120,
      child: LinearProgressIndicator(semanticsLabel: 'Loading'),
    ),
  );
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
  Widget build(BuildContext context) => HaqSection(
    title: AppLocalizations.of(context).nextSteps,
    gap: LongPage.of(context) ? 11 : 14,
    child: HaqSteps(steps),
  );
}
