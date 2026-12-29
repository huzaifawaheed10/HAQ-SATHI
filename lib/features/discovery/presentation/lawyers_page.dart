import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/citizen_navigation.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/platform/phone_location.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../profile/presentation/citizen_profile_controller.dart';
import '../domain/lawyer_directory.dart';
import 'lawyer_directory_provider.dart';
import 'lawyer_search_controller.dart';
import 'location_off_view.dart';

/// The frame of the two pages with lawyers: their title and city, and what
/// they show while the list loads (S23), when it cannot be loaded, and while
/// there is neither a city nor a location (S24).
class LawyersPage extends ConsumerWidget {
  const LawyersPage({super.key, required this.title, required this.builder});
  final String title;

  /// [city] is '' for all cities.
  final List<Widget> Function(
    BuildContext context,
    LawyerDirectory directory,
    String city,
  )
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final profile = ref.watch(citizenProfileControllerProvider);
    final search = ref.watch(lawyerSearchProvider);
    final home = profile is ProfileReady
        ? profile.profile.city?.trim() ?? ''
        : '';
    final city = search.city ?? home;
    final provider = lawyerDirectoryProvider(owner);
    final state = ref.watch(provider);
    final directory = state.isLoading || state.hasError ? null : state.value;

    final noCity =
        profile is ProfileReady &&
        home.isEmpty &&
        search.city == null &&
        search.place == null;
    final placeOff =
        noCity ||
        search.problem == LocationProblem.off ||
        search.problem == LocationProblem.denied;
    // The list waits for the city, so that it does not change its order.
    final loading = state.isLoading || profile is ProfileLoading;

    return EntryPage(
      title: placeOff ? text.directoryTitle : title,
      chip: placeOff
          ? HaqChip(text.placeOffChip)
          : city.isEmpty
          ? null
          : HaqChip(cityLabel(city, urdu: ur)),
      bottomNavigationBar: const CitizenNavigation(),
      gap: 10,
      children: placeOff
          ? [
              LocationOffView(
                city: city,
                onContinue: (city) {
                  ref.read(lawyerSearchProvider.notifier).chooseCity(city);
                  if (home.isEmpty) {
                    ref
                        .read(citizenProfileControllerProvider.notifier)
                        .saveCity(city);
                  }
                },
              ),
            ]
          : loading
          ? const [_Loading()]
          : directory == null
          ? [
              EntryCard(child: Text(text.directoryError)),
              OutlinedButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(text.retry),
              ),
            ]
          : builder(context, directory, city),
    );
  }
}

/// S23: the shape of five lawyers while the list loads.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          text.directoryLoading,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall!.copyWith(
            color: HaqPalette.of(context).mute,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        _Pulse(
          child: Column(
            children: [
              for (var i = 0; i < 5; i++)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: _CardShape(),
                ),
            ],
          ),
        ),
        HaqNote(text.directoryLoadingNote),
      ],
    );
  }
}

class _CardShape extends StatelessWidget {
  const _CardShape();

  @override
  Widget build(BuildContext context) {
    final line = HaqPalette.of(context).line;
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: line,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
    return ExcludeSemantics(
      child: EntryCard(
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: line,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [bar(.75, 10), const SizedBox(height: 8), bar(.5, 8)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fades [child] in and out, or holds it still when the system asks for
/// reduced motion.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.5,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      controller
        ..stop()
        ..value = 1;
    } else if (!controller.isAnimating) {
      controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: controller, child: widget.child);
}
