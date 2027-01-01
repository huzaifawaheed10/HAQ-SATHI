import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../domain/lawyer.dart';
import 'discovery_providers.dart';

class FilterScreen extends ConsumerStatefulWidget {
  const FilterScreen({super.key});

  @override
  ConsumerState<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends ConsumerState<FilterScreen> {
  static const _feeCeiling = 10000;
  late LawyerFilter _start = ref.read(lawyerFilterProvider);
  late final Set<ExperienceBand> _experience = {..._start.experience};
  late final Set<int> _areas = {..._start.areaIds};
  late final Set<String> _languages = {..._start.languages};
  late int? _distance = _start.maxDistanceKm;
  late int _fee = (_start.maxFeePaisa ?? _feeCeiling * 100) ~/ 100;
  late bool _free = _start.freeOnly;
  late bool _available = _start.availableOnly;

  LawyerFilter get _filter => LawyerFilter(
    query: _start.query,
    city: _start.city,
    experience: _experience,
    areaIds: _areas,
    languages: _languages,
    maxDistanceKm: _distance,
    maxFeePaisa: _fee >= _feeCeiling ? null : _fee * 100,
    freeOnly: _free,
    availableOnly: _available,
  );

  void _toggle<T>(Set<T> set, T value) =>
      setState(() => set.contains(value) ? set.remove(value) : set.add(value));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final origin = ref.watch(liveLocationProvider);
    final canMeasure = origin != null || _start.city != null;
    final areas = ref.watch(practiceAreasProvider).value ?? const [];
    final lawyers = ref.watch(listedLawyersProvider).value;
    return HaqScaffold(
      title: l.filterBy,
      closable: true,
      bottom: Row(
        spacing: 10,
        children: [
          Expanded(
            child: ActionButton(
              l.reset,
              tone: ActionTone.outline,
              onPressed: () async => setState(() {
                _start = LawyerFilter(query: _start.query, city: _start.city);
                _experience.clear();
                _areas.clear();
                _languages.clear();
                _distance = null;
                _fee = _feeCeiling;
                _free = false;
                _available = true;
              }),
            ),
          ),
          Expanded(
            child: ActionButton(
              l.applyFilters,
              onPressed: () async {
                ref.read(lawyerFilterProvider.notifier).apply(_filter);
                context.pop();
              },
            ),
          ),
        ],
      ),
      children: [
        FieldLabel(l.workExperience),
        Column(
          children: [
            for (final (band, label) in [
              (ExperienceBand.under1, l.expUnder1),
              (ExperienceBand.from1, l.expRange('1', '5')),
              (ExperienceBand.from5, l.expRange('5', '10')),
              (ExperienceBand.from10, l.expRange('10', '15')),
              (ExperienceBand.from15, l.exp15),
            ])
              MergeSemantics(
                child: InkWell(
                  onTap: () => _toggle(_experience, band),
                  child: Row(
                    spacing: 8,
                    children: [
                      Checkbox(
                        value: _experience.contains(band),
                        visualDensity: const VisualDensity(
                          horizontal: -4,
                          vertical: -1,
                        ),
                        activeColor: HaqColors.green,
                        checkColor: Colors.white,
                        side: BorderSide(color: context.haq.line, width: 1.6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        onChanged: (_) => _toggle(_experience, band),
                      ),
                      Expanded(child: Text(label)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        FieldLabel(l.distance),
        if (!canMeasure)
          Text(l.distanceNeedsPlace, style: context.text.bodySmall)
        else
          ChoiceChips<int?>(
            options: {
              5: l.km('5'),
              10: l.km('10'),
              25: l.km('25'),
              null: l.any,
            },
            selected: {_distance},
            onSelected: (value) => setState(() => _distance = value),
          ),
        FieldLabel(l.consultationFee),
        Slider(
          max: _feeCeiling.toDouble(),
          divisions: 20,
          value: _fee.clamp(0, _feeCeiling).toDouble(),
          label: context.rupees(_fee * 100),
          onChanged: (value) => setState(() => _fee = value.round()),
        ),
        Text(
          _fee >= _feeCeiling ? l.anyFee : l.upTo(context.rupees(_fee * 100)),
          style: context.text.bodySmall,
        ),
        FieldLabel(l.category),
        ChoiceChips(
          options: {
            for (final area in areas) area.id: area.name(urdu: context.isUrdu),
          },
          selected: _areas,
          onSelected: (value) => _toggle(_areas, value),
        ),
        FieldLabel(l.language),
        ChoiceChips(
          options: spokenLanguages,
          selected: _languages,
          onSelected: (value) => _toggle(_languages, value),
        ),
        SwitchRow(
          label: l.freeOnly,
          value: _free,
          onChanged: (value) => setState(() => _free = value),
        ),
        SwitchRow(
          label: l.availableNow,
          value: _available,
          onChanged: (value) => setState(() => _available = value),
        ),
        if (lawyers != null)
          InfoNote(
            l.lawyersFound(
              rankLawyers(lawyers, _filter, origin: origin).length,
            ),
          ),
      ],
    );
  }
}
