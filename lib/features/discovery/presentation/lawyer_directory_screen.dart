import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/lawyer_directory.dart';
import '../domain/lawyer_search.dart';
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

/// The areas on the tiles, by their English names, with a picture for each.
const _tiles = [
  ('property', Icons.home_outlined),
  ('criminal', Icons.balance),
  ('family', Icons.people_outline_rounded),
  ('labour', Icons.work_outline_rounded),
  ('constitutional and human rights', Icons.shield_outlined),
  ('tax', Icons.receipt_long_outlined),
];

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

  @override
  Widget build(BuildContext context) => LawyersPage(
    title: AppLocalizations.of(context).directoryTitle,
    builder: _content,
  );

  List<Widget> _content(
    BuildContext context,
    LawyerDirectory directory,
    String city,
  ) {
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    final place = ref.watch(lawyerSearchProvider).place;
    final name = _name.text.trim();
    final nearby = searchLawyers(
      directory.lawyers,
      const LawyerFilters(),
      from: place,
      city: city,
    );
    return [
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _name,
              maxLength: 120,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: text.directorySearch,
                counterText: '',
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _filter,
            tooltip: text.directoryFilterTitle,
            style: IconButton.styleFrom(
              backgroundColor: p.mint,
              foregroundColor: p.green,
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.tune_rounded, size: 20),
          ),
        ],
      ),
      HaqNote(text.directoryIntro),
      if (name.isNotEmpty)
        ..._found(context, directory, city, name)
      else ...[
        if (directory.categories.isNotEmpty) ...[
          _Heading(text.discoverCategories),
          _Tiles(
            directory.categories,
            onChosen: (area) => _openList(LawyerFilters(categoryId: area.id)),
          ),
        ],
        // The room to tap the title is the space between it and the cards.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(
              text.discoverNearby,
              onTap: () => _openList(const LawyerFilters()),
            ),
            if (nearby.isEmpty)
              EntryCard(
                child: Text(
                  directory.lawyers.isEmpty
                      ? text.directoryNobody
                      : text.directoryEmpty,
                ),
              )
            else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _NearbyCard(nearby.first)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: nearby.length > 1
                          ? _NearbyCard(nearby[1])
                          : const SizedBox(),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (nearby.isNotEmpty) ...[
          _Heading(text.discoverTop),
          for (final lawyer in topLawyers(directory.lawyers))
            _LawyerRow(lawyer),
        ],
      ],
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
    if (found.isEmpty) {
      return [
        EntryCard(child: Text(AppLocalizations.of(context).discoverNoName)),
      ];
    }
    return [for (final one in found.take(20)) _LawyerRow(one.lawyer)];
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
      return Padding(padding: const EdgeInsets.only(top: 4), child: title);
    }
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Flexible(child: title),
                Icon(
                  Icons.chevron_right_rounded,
                  color: HaqPalette.of(context).mute,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The areas with a picture, all of them in one row.
class _Tiles extends StatelessWidget {
  const _Tiles(this.areas, {required this.onChosen});
  final List<PracticeCategory> areas;
  final ValueChanged<PracticeCategory> onChosen;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final text = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        for (final (name, icon) in _tiles)
          for (final area in areas)
            if (area.nameEn.toLowerCase() == name)
              Expanded(
                child: MergeSemantics(
                  child: Semantics(
                    button: true,
                    child: InkWell(
                      onTap: () => onChosen(area),
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        children: [
                          AspectRatio(
                            aspectRatio: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: p.mint,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(icon, color: p.green),
                            ),
                          ),
                          const SizedBox(height: 4),
                          // A long name or large text gets smaller, so that
                          // it stays under its picture.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              name.startsWith('constitutional')
                                  ? text.discoverRights
                                  : area.label(language),
                              style: Theme.of(context).textTheme.labelSmall!
                                  .copyWith(color: p.ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ],
    );
  }
}

/// A card that opens the page of a lawyer.
class _OpensLawyer extends StatelessWidget {
  const _OpensLawyer(this.lawyer, {required this.child});
  final DirectoryLawyer lawyer;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: Material(
        color: HaqPalette.of(context).card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: HaqPalette.of(context).line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(lawyerPath(lawyer.id)),
          child: Padding(padding: const EdgeInsets.all(10), child: child),
        ),
      ),
    ),
  );
}

class _NearbyCard extends StatelessWidget {
  const _NearbyCard(this.found);
  final FoundLawyer found;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final lawyer = found.lawyer;
    final city = lawyer.city?.trim() ?? '';
    return _OpensLawyer(
      lawyer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: double.infinity,
              height: 80,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: HaqPalette.accent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                HaqInitials.of(lawyer.name),
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontFamilyFallback: ['NotoNastaliqUrdu'],
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          RatingLine(lawyer),
          Text(lawyerName(context, lawyer), style: texts.titleSmall),
          Text(
            [
              areasLabel(context, lawyer, most: 1),
              distanceLabel(text, found) ??
                  (city.isEmpty
                      ? ''
                      : cityLabel(city, urdu: isUrduContext(context))),
            ].where((part) => part.isNotEmpty).join(' · '),
            style: texts.bodySmall!.copyWith(
              color: HaqPalette.of(context).mute,
            ),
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
    return _OpensLawyer(
      lawyer,
      child: Row(
        children: [
          HaqInitials(lawyer.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lawyerName(context, lawyer), style: texts.titleSmall),
                Text(
                  [
                    areasLabel(context, lawyer, most: 1),
                    text.yearsShort(lawyer.experienceYears),
                  ].where((part) => part.isNotEmpty).join(' · '),
                  style: texts.bodySmall!.copyWith(color: p.mute),
                ),
                RatingLine(lawyer),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .3,
            ),
            child: Text(
              feeLabel(context, lawyer),
              textAlign: TextAlign.end,
              style: texts.labelLarge!.copyWith(
                color: p.green,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
