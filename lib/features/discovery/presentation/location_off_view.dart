import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/platform/phone_location.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'lawyer_parts.dart';
import 'lawyer_search_controller.dart';

/// S24 "Location is off": a city instead, or the location after all.
class LocationOffView extends ConsumerStatefulWidget {
  const LocationOffView({
    super.key,
    required this.city,
    required this.onContinue,
  });

  /// The city that is chosen at first, or ''.
  final String city;
  final ValueChanged<String> onContinue;

  @override
  ConsumerState<LocationOffView> createState() => _LocationOffViewState();
}

class _LocationOffViewState extends ConsumerState<LocationOffView> {
  static const _offered = ['Peshawar', 'Islamabad', 'Lahore', 'Karachi'];
  late String _city = widget.city;

  /// Whether the settings of the phone were opened from here.
  bool _inSettings = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!_inSettings) return;
        _inSettings = false;
        ref.read(lawyerSearchProvider.notifier).nearMe();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _turnOn() async {
    final problem = await ref.read(lawyerSearchProvider.notifier).turnOn();
    _inSettings = problem != null && problem != LocationProblem.notFound;
  }

  Future<void> _continue() async {
    final city = _city.isNotEmpty ? _city : await chooseCityFrom(context) ?? '';
    if (city.isNotEmpty && mounted) widget.onContinue(city);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final search = ref.watch(lawyerSearchProvider);
    final offered = [
      if (widget.city.isNotEmpty &&
          !_offered.any((city) => cityNamed(widget.city)?.en == city))
        widget.city,
      ..._offered,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          text.placeOffText,
          style: texts.bodyMedium!.copyWith(color: p.inkSoft),
        ),
        const SizedBox(height: 19),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final city in offered)
              HaqChoice(
                label: cityLabel(city, urdu: ur),
                size: KeySize.choice,
                selected: sameChosen(city),
                onSelected: (_) => setState(() => _city = city),
              ),
          ],
        ),
        const SizedBox(height: 19),
        FilledButton.icon(
          style: haqKey(context, kind: KeyKind.main, size: KeySize.large),
          onPressed: search.locating ? null : _turnOn,
          icon: const Icon(HaqIcons.pin),
          label: Text(
            search.locating ? text.nearbyLocating : text.placeOffTurnOn,
            textAlign: TextAlign.center,
          ),
        ),
        if (search.problem == LocationProblem.notFound && !search.locating) ...[
          const SizedBox(height: 14),
          Text(
            text.nearbyNoPlace,
            style: texts.bodySmall!.copyWith(color: p.redText),
          ),
        ],
        const SizedBox(height: 15),
        OutlinedButton(
          onPressed: _continue,
          child: Text(text.placeOffContinue, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 22),
        HaqNote(text.placeOffNote),
        const SizedBox(height: 22),
        HaqSection(
          title: text.placeOffHow,
          child: HaqBullets([
            text.placeOffNearest,
            text.placeOffChange,
            text.placeOffRights,
          ]),
        ),
      ],
    );
  }

  bool sameChosen(String city) =>
      _city.isNotEmpty &&
      (cityNamed(_city)?.en ?? _city) == (cityNamed(city)?.en ?? city);
}
