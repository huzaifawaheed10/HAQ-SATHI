import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/text/mid_dot.dart';
import '../../../core/text/text_size.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/lawyer_directory.dart';
import '../domain/lawyer_search.dart';
import 'categories.dart';
import 'lawyer_parts.dart';
import 'lawyer_search_controller.dart';
import 'lawyers_page.dart';

/// S14 Find a Lawyer, the first page of the Lawyers tab.
class LawyerDirectoryScreen extends ConsumerStatefulWidget {
  const LawyerDirectoryScreen({super.key});

  @override
  ConsumerState<LawyerDirectoryScreen> createState() =>
      _LawyerDirectoryScreenState();
}

class _LawyerDirectoryScreenState extends ConsumerState<LawyerDirectoryScreen> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _openList(LawyerFilters filters) {
    ref.read(lawyerSearchProvider.notifier).apply(filters);
    context.push(nearbyLawyersPath);
  }

  Future<void> _filter() async {
    final applied = await context.push<bool>(lawyerFiltersPath);
    if ((applied ?? false) && mounted) context.push(nearbyLawyersPath);
  }

  Future<void> _chooseCity(String current) async {
    final city = await chooseCityFrom(
      context,
      allCities: true,
      chosen: current,
    );
    if (city == null || !mounted) return;
    ref.read(lawyerSearchProvider.notifier).chooseCity(city);
  }

  @override
  Widget build(BuildContext context) => LawyersPage(
    title: AppLocalizations.of(context).directoryTitle,
    head: _head,
    gap: 12,
    place: (context, city) => _PlaceKey(city, onTap: () => _chooseCity(city)),
    builder: _content,
  );

  /// The search, and the categories on the edge of the sheet.
  PageHead _head(BuildContext context, LawyerDirectory directory, String city) {
    final text = AppLocalizations.of(context);
    final areas = directory.categories;
    final searching = _name.text.trim().isNotEmpty;
    final look = InputDecorationTheme.of(context);
    OutlineInputBorder rounder(InputBorder? border) =>
        (border! as OutlineInputBorder).copyWith(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
        );
    return PageHead(
      scene: HeadScene.khyber,
      titleSize: 27,
      sheetAt: 244,
      light: FieldLight.below,
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Semantics(
              label: text.directorySearch,
              child: TextField(
                controller: _name,
                maxLength: 120,
                textInputAction: TextInputAction.search,
                enableIMEPersonalizedLearning: false,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: text.directorySearch,
                  // In large letters it needs two lines, a name only one.
                  maintainHintSize: false,
                  counterText: '',
                  contentPadding: const EdgeInsetsDirectional.only(
                    top: 12,
                    bottom: 12,
                    end: 14,
                  ),
                  prefixIcon: Padding(
                    // Material adds 4 dp between the sign and the text.
                    padding: const EdgeInsetsDirectional.only(
                      start: 14,
                      end: 5,
                    ),
                    child: Icon(
                      HaqIcons.search,
                      size: 21,
                      color: HaqPalette.of(context).mute,
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(),
                  // On the green field it needs no line.
                  enabledBorder: rounder(look.enabledBorder)
                      .copyWith(borderSide: BorderSide.none),
                  focusedBorder: rounder(look.focusedBorder),
                ),
              ),
            ),
          ),
          Tooltip(
            message: text.directoryFilterTitle,
            child: OutlinedButton(
              style: haqKey(
                context,
                kind: KeyKind.quiet,
                size: KeySize.medium,
                corner: 16,
                padding: const EdgeInsets.symmetric(horizontal: 13.5),
              ),
              onPressed: _filter,
              child: const Icon(HaqIcons.sliders, size: 23),
            ),
          ),
        ],
      ),
      wide: areas.isEmpty || searching
          ? null
          : Categories(
              areas,
              label: text.discoverCategories,
              onChosen: (area) => _openList(LawyerFilters(categoryId: area.id)),
            ),
      overlap: areas.isEmpty || searching ? 0 : Categories.overlap(context),
    );
  }

  List<Widget> _content(
    BuildContext context,
    LawyerDirectory directory,
    String city,
  ) {
    final text = AppLocalizations.of(context);
    final place = ref.watch(lawyerSearchProvider).place;
    final name = _name.text.trim();
    final nearby = searchLawyers(
      directory.lawyers,
      const LawyerFilters(),
      from: place,
      city: city,
    );
    if (name.isNotEmpty) return _found(context, directory, city, name);
    return [
      HaqNote(text.directoryIntro),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 1,
        children: [
          _Heading(
            text.discoverNearby,
            onTap: () => _openList(const LawyerFilters()),
          ),
          if (nearby.isEmpty)
            Text(
              directory.lawyers.isEmpty
                  ? text.directoryNobody
                  : text.directoryEmpty,
            )
          else
            _NearbyLawyers(nearby.take(2).toList()),
        ],
      ),
      if (nearby.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            _Heading(text.discoverTop),
            HaqRows([
              for (final lawyer in topLawyers(directory.lawyers))
                _LawyerRow(lawyer),
            ]),
          ],
        ),
    ];
  }

  /// What the name in the field finds, also a lawyer who is busy.
  List<Widget> _found(
    BuildContext context,
    LawyerDirectory directory,
    String city,
    String name,
  ) {
    final found = searchLawyers(
      directory.lawyers,
      const LawyerFilters(availableOnly: false),
      name: name,
      city: city,
    );
    return [
      if (found.isEmpty)
        Text(AppLocalizations.of(context).discoverNoName)
      else
        HaqRows([for (final one in found.take(20)) _LawyerRow(one.lawyer)]),
    ];
  }
}

/// The city, as a button to change it.
class _PlaceKey extends StatelessWidget {
  const _PlaceKey(this.city, {required this.onTap});
  final String city;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final label = city.isEmpty
        ? text.nearbyAllCities
        : cityLabel(city, urdu: isUrduContext(context));
    return Semantics(
      button: true,
      label: text.discoverCity(label),
      excludeSemantics: true,
      onTap: onTap,
      child: OutlinedButton(
        style: haqKey(
          context,
          kind: KeyKind.quiet,
          size: KeySize.tiny,
          padding: const EdgeInsetsDirectional.only(start: 10, end: 14),
        ),
        onPressed: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            const Icon(HaqIcons.pin, size: 19),
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

/// The title of a part of the page. With [onTap] it leads to all of it.
class _Heading extends StatelessWidget {
  const _Heading(this.label, {this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final title = Text(label, style: Theme.of(context).textTheme.titleMedium);
    if (onTap == null) {
      return Padding(padding: const EdgeInsets.only(top: 12), child: title);
    }
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            // The higher Urdu line also keeps its distance to the plates.
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Flexible(child: title),
                  Icon(HaqIcons.forward, color: HaqPalette.of(context).mute),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two lawyers side by side: the plate, how good and how far they are, and the
/// way to ask. The plates are equally high, whatever stands on them.
class _NearbyLawyers extends StatelessWidget {
  const _NearbyLawyers(this.found);

  /// One or two.
  final List<FoundLawyer> found;

  @override
  Widget build(BuildContext context) {
    // Large letters and long names need the whole width for one of them.
    return LayoutBuilder(
      builder: (context, box) {
        final room = (box.maxWidth - 14) / 2 - 40;
        final large =
            MediaQuery.textScalerOf(context).scale(16) > 21 ||
            found.any(
              (one) =>
                  textSize(
                    context,
                    _name(context, one.lawyer),
                    HaqPlate.nameStyle(context, 17),
                  ).word >
                  room,
            );
        if (!large) return _beside(context, found, columns: 2);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            for (final one in found) _beside(context, [one], columns: 1),
          ],
        );
      },
    );
  }

  /// The line below says that they are an advocate.
  static String _name(BuildContext context, DirectoryLawyer lawyer) =>
      withoutTitle(lawyerName(context, lawyer));

  Widget _beside(
    BuildContext context,
    List<FoundLawyer> found, {
    required int columns,
  }) {
    final text = AppLocalizations.of(context);
    // A screen reader says everything about the first one, then the second.
    Widget row(int place, Widget Function(FoundLawyer) part) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          for (var at = 0; at < columns; at++)
            Expanded(
              child: at < found.length
                  ? Semantics(
                      sortKey: OrdinalSortKey(at * 3.0 + place),
                      child: part(found[at]),
                    )
                  : const SizedBox(),
            ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(0, (found) => _plate(context, found.lawyer)),
        const SizedBox(height: 9),
        row(1, (found) => _news(context, found)),
        const SizedBox(height: 9),
        row(
          2,
          (found) => FilledButton(
            style: haqKey(
              context,
              kind: KeyKind.main,
              size: KeySize.medium,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            onPressed: () => context.push(lawyerRequestPath(found.lawyer)),
            child: Text(text.lawyerSendRequest, textAlign: TextAlign.center),
          ),
        ),
        // The thickness of the button.
        const SizedBox(height: 5),
      ],
    );
  }

  Widget _plate(BuildContext context, DirectoryLawyer lawyer) {
    final area = areasLabel(context, lawyer, most: 1);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: HaqPlate.half(
          name: _name(context, lawyer),
          line: area.isEmpty
              ? null
              : AppLocalizations.of(context).discoverAdvocate(area),
          onTap: () => context.push(lawyerPath(lawyer.id)),
        ),
      ),
    );
  }

  Widget _news(BuildContext context, FoundLawyer found) {
    final city = found.lawyer.city?.trim() ?? '';
    final where =
        distanceLabel(AppLocalizations.of(context), found) ??
        (city.isEmpty ? '' : cityLabel(city, urdu: isUrduContext(context)));
    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        children: [
          RatingLine(found.lawyer),
          if (where.isNotEmpty)
            Text(
              where,
              style: Theme.of(context).textTheme.bodySmall!
                  .copyWith(
                    color: HaqPalette.of(context).inkSoft,
                    fontWeight: FontWeight.w500,
                  )
                  .apply(fontSizeDelta: -.5),
            ),
        ],
      ),
    );
  }
}

class _LawyerRow extends StatelessWidget {
  const _LawyerRow(this.lawyer);
  final DirectoryLawyer lawyer;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push(lawyerPath(lawyer.id)),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: BesideOrBelow(
              below: 0,
              start: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lawyerName(context, lawyer),
                    style: texts.titleSmall!
                        .copyWith(fontWeight: FontWeight.w700)
                        .apply(fontSizeDelta: -1),
                  ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    children: [
                      Text(
                        [
                          areasLabel(context, lawyer, most: 1),
                          text.yearsShort(lawyer.experienceYears),
                        ].where((part) => part.isNotEmpty).join(midDot),
                        style: texts.bodySmall!.copyWith(color: p.mute),
                      ),
                      RatingLine(lawyer),
                    ],
                  ),
                ],
              ),
              end: Text(
                feeLabel(context, lawyer),
                style: texts.bodyMedium!.copyWith(
                  color: p.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
