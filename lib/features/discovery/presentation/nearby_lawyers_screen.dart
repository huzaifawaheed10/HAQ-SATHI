import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/platform/phone_location.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/lawyer_directory.dart';
import '../domain/lawyer_search.dart';
import 'lawyer_parts.dart';
import 'lawyer_search_controller.dart';
import 'lawyers_page.dart';

/// S09 Nearby Lawyers: the whole list, by distance or by city.
class NearbyLawyersScreen extends ConsumerStatefulWidget {
  const NearbyLawyersScreen({super.key});

  @override
  ConsumerState<NearbyLawyersScreen> createState() =>
      _NearbyLawyersScreenState();
}

class _NearbyLawyersScreenState extends ConsumerState<NearbyLawyersScreen> {
  static const _page = 20;
  static const _popular = ['criminal', 'family', 'property', 'labour'];
  int _shown = _page;

  Future<void> _chooseCity(String current) async {
    final city = await chooseCityFrom(
      context,
      allCities: true,
      chosen: current,
    );
    if (city == null || !mounted) return;
    ref.read(lawyerSearchProvider.notifier).chooseCity(city);
    setState(() => _shown = _page);
  }

  void _filters() => context.push(lawyerFiltersPath);

  @override
  Widget build(BuildContext context) => LawyersPage(
    title: AppLocalizations.of(context).nearbyTitle,
    builder: _content,
  );

  List<Widget> _content(
    BuildContext context,
    LawyerDirectory directory,
    String city,
  ) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final search = ref.watch(lawyerSearchProvider);
    final controller = ref.read(lawyerSearchProvider.notifier);
    final near = search.place != null;
    final filters = search.filters;
    final all = searchLawyers(
      directory.lawyers,
      filters,
      from: search.place,
      city: city,
    );
    final shown = all.take(_shown).toList();
    // The city comes first while there is no place to count from.
    final others = near || city.isEmpty
        ? -1
        : shown.indexWhere((one) => !sameCity(one.lawyer.city, city));
    final filterText = filtersLabel(context, filters, directory.categories);

    return [
      EntryCard(
        chips: true,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            HaqChoice(
              label: search.locating ? text.nearbyLocating : text.nearbyMe,
              selected: near,
              soft: true,
              onSelected: search.locating ? null : (_) => controller.nearMe(),
            ),
            HaqChoice(
              label: text.nearbyCity(
                city.isEmpty ? text.nearbyAllCities : cityLabel(city, urdu: ur),
              ),
              selected: !near,
              soft: true,
              opensList: true,
              onSelected: (_) => _chooseCity(city),
            ),
            // Not in the design: without it nobody would see that a filter
            // is on.
            if (filterText.isNotEmpty)
              HaqChoice(
                label: filterText,
                selected: true,
                soft: true,
                onSelected: (_) => _filters(),
              ),
          ],
        ),
      ),
      if (search.problem == LocationProblem.notFound && !search.locating)
        Text(
          text.nearbyNoPlace,
          style: texts.bodySmall!.copyWith(color: p.redInk),
        ),
      if (all.isEmpty)
        EntryCard(
          child: Text(
            directory.lawyers.isEmpty
                ? text.directoryNobody
                : text.directoryEmpty,
          ),
        ),
      for (final (index, found) in shown.indexed) ...[
        if (index == others)
          Text(
            text.nearbyOtherCities,
            style: texts.labelMedium!.copyWith(color: p.mute),
          ),
        LawyerCard(
          found,
          key: ValueKey(found.lawyer.id),
          categoryId: filters.categoryId,
        ),
      ],
      if (all.length > shown.length)
        OutlinedButton(
          onPressed: () => setState(() => _shown += _page),
          child: Text(text.nearbyMore),
        ),
      HaqNoteBox(
        child: LinkedText(
          text.nearbyNote,
          onTap: [_filters],
          style: HaqNoteBox.style(context),
        ),
      ),
      OutlinedButton(
        onPressed: () => context.go(lawyerDirectoryPath),
        child: Text(text.nearbyBrowse, textAlign: TextAlign.center),
      ),
      if (directory.categories.isNotEmpty)
        EntryCard(
          title: text.nearbyPopular,
          chips: true,
          child: Wrap(
            spacing: 6,
            children: [
              for (final name in _popular)
                for (final area in directory.categories)
                  if (area.nameEn.toLowerCase() == name)
                    HaqChoice(
                      label: area.label(ur ? 'ur' : 'en'),
                      selected: filters.categoryId == area.id,
                      onSelected: (_) {
                        controller.apply(
                          filters.copyWith(
                            categoryId: () =>
                                filters.categoryId == area.id ? null : area.id,
                          ),
                        );
                        setState(() => _shown = _page);
                      },
                    ),
            ],
          ),
        ),
    ];
  }
}
