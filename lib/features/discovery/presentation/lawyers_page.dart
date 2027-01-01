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
  const LawyersPage({
    super.key,
    required this.title,
    required this.head,
    this.gap,
    this.first,
    this.place,
    required this.builder,
  });
  final String title;

  /// The city is '' for all cities, here and below.
  final PageHead Function(
    BuildContext context,
    LawyerDirectory directory,
    String city,
  )
  head;

  /// Between two parts of the page, and above the first one.
  final double? gap;
  final double? first;

  /// Beside the [title]. A label with the city when there is none.
  final Widget Function(BuildContext context, String city)? place;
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

    if (placeOff) {
      return EntryPage(
        title: text.directoryTitle,
        head: PageHead(
          scene: HeadScene.khyber,
          sheetAt: 198,
          object: const HeadObject('pin_off', size: 188, top: 42.8, end: 2),
          big: text.placeOffTitle,
        ),
        chip: HaqChip(text.placeOffChip),
        bottomNavigationBar: const CitizenNavigation(),
        children: [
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
        ],
      );
    }
    final label = city.isEmpty ? null : HaqChip(cityLabel(city, urdu: ur));
    if (loading || directory == null) {
      return EntryPage(
        title: title,
        head: loading
            ? PageHead(
                scene: HeadScene.khyber,
                sheetAt: 212,
                object: const HeadObject(
                  'hourglass',
                  size: 168,
                  top: 74.8,
                  end: 14,
                  air: 12,
                ),
                bigSize: 21,
                big: text.directoryLoading,
              )
            : const PageHead(scene: HeadScene.khyber),
        chip: label,
        bottomNavigationBar: const CitizenNavigation(),
        children: loading
            ? [const _Loading(), HaqNote(text.directoryLoadingNote)]
            : [
                Text(text.directoryError),
                OutlinedButton(
                  onPressed: () => ref.invalidate(provider),
                  child: Text(text.retry),
                ),
              ],
      );
    }
    return EntryPage(
      title: title,
      head: head(context, directory, city),
      gap: gap,
      first: first,
      chip: place?.call(context, city) ?? label,
      bottomNavigationBar: const CitizenNavigation(),
      children: builder(context, directory, city),
    );
  }
}

/// S23: the plates of five lawyers without their names while the list loads.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).directoryLoading,
    liveRegion: true,
    child: _Pulse(
      child: Column(
        spacing: 22,
        children: [for (var i = 0; i < 5; i++) const HaqBlankRow()],
      ),
    ),
  );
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
