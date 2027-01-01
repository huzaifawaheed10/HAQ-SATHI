import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/platform/phone_location.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/lawyer_directory.dart';
import '../domain/lawyer_search.dart';
import 'categories.dart';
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
    head: _head,
    gap: 11,
    first: 20,
    builder: _content,
  );

  /// By distance or by city, beside the pin.
  PageHead _head(BuildContext context, LawyerDirectory directory, String city) {
    final text = AppLocalizations.of(context);
    final search = ref.watch(lawyerSearchProvider);
    final near = search.place != null;
    final filterText = filtersLabel(
      context,
      search.filters,
      directory.categories,
    );
    return PageHead(
      scene: HeadScene.khyber,
      titleSize: 23,
      sheetAt: 182,
      object: const HeadObject('pin', size: 148, top: 65.2, end: 12),
      keys: true,
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          HaqChoice(
            label: search.locating ? text.nearbyLocating : text.nearbyMe,
            selected: near,
            onSelected: search.locating
                ? null
                : (_) => ref.read(lawyerSearchProvider.notifier).nearMe(),
          ),
          HaqChoice(
            label: text.nearbyCity(
              city.isEmpty
                  ? text.nearbyAllCities
                  : cityLabel(city, urdu: isUrduContext(context)),
            ),
            selected: !near,
            opensList: true,
            onSelected: (_) => _chooseCity(city),
          ),
          // Not in the design: without it nobody would see that a filter is
          // on.
          if (filterText.isNotEmpty)
            HaqChoice(
              label: filterText,
              selected: true,
              onSelected: (_) => _filters(),
            ),
        ],
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    LawyerDirectory directory,
    String city,
  ) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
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

    return [
      if (search.problem == LocationProblem.notFound && !search.locating)
        Text(
          text.nearbyNoPlace,
          style: texts.bodySmall!.copyWith(color: p.redText),
        ),
      if (all.isEmpty)
        Text(
          directory.lawyers.isEmpty
              ? text.directoryNobody
              : text.directoryEmpty,
        ),
      for (final (index, found) in shown.indexed) ...[
        if (index == others)
          Text(text.nearbyOtherCities, style: texts.titleMedium),
        LawyerCard(
          found,
          key: ValueKey(found.lawyer.id),
          categoryId: filters.categoryId,
        ),
        if (index < shown.length - 1) const HaqLine(),
      ],
      if (all.length > shown.length)
        OutlinedButton(
          onPressed: () => setState(() => _shown += _page),
          child: Text(text.nearbyMore),
        ),
      HaqNote.of(
        LinkedText(
          text.nearbyNote,
          onTap: [_filters],
          style: HaqNote.style(context),
        ),
      ),
      if (directory.categories.isNotEmpty)
        HaqSection(
          title: text.nearbyPopular,
          gap: 9,
          child: CategoryChoice(
            [
              for (final name in popularAreas)
                for (final area in directory.categories)
                  if (area.nameEn.toLowerCase() == name) area,
            ],
            chosen: filters.categoryId,
            onChosen: (area) {
              controller.apply(
                filters.copyWith(
                  categoryId: () =>
                      filters.categoryId == area.id ? null : area.id,
                ),
              );
              setState(() => _shown = _page);
            },
          ),
        ),
      OutlinedButton(
        onPressed: () => context.go(lawyerDirectoryPath),
        child: Text(text.nearbyBrowse, textAlign: TextAlign.center),
      ),
    ];
  }
}
