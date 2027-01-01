import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/platform/device_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../domain/lawyer.dart';
import 'discovery_providers.dart';
import 'lawyer_widgets.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  late final _search = TextEditingController(
    text: ref.read(lawyerFilterProvider).query,
  );
  LocationResult? _location;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _nearMe() async {
    final result = await ref.read(liveLocationProvider.notifier).locate();
    if (mounted) setState(() => _location = result);
  }

  Future<void> _chooseCity() async {
    final picked = await pickCity(context);
    if (picked == null) return;
    await ref
        .read(lawyerFilterProvider.notifier)
        .chooseCity(picked.isEmpty ? null : picked);
    if (mounted) setState(() => _location = null);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final filter = ref.watch(lawyerFilterProvider);
    final notifier = ref.read(lawyerFilterProvider.notifier);
    final located = ref.watch(liveLocationProvider) != null;
    final areas = ref.watch(practiceAreasProvider).value ?? const [];
    final blocked = _location != null && _location != LocationResult.granted;
    Future<void> refresh() async {
      ref.invalidate(practiceAreasProvider);
      ref.invalidate(listedLawyersProvider);
      await ref
          .read(listedLawyersProvider.future)
          .then<void>((_) {}, onError: (_) {});
    }

    return HaqScaffold(
      title: l.findLawyerTitle,
      scene: HeaderScene.khyber,
      onRefresh: refresh,
      actions: [
        PillButton(
          filter.city ?? l.allCities,
          icon: LucideIcons.mapPin,
          onTap: _chooseCity,
        ),
      ],
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l.searchLawyer,
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                ),
                onChanged: (value) => notifier.apply(filter.withQuery(value)),
              ),
            ),
            IconButton.filledTonal(
              tooltip: l.filter,
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: context.haq.mint,
                foregroundColor: context.haq.onMint,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => context.push('/lawyers/filter'),
              icon: const Icon(LucideIcons.slidersHorizontal, size: 20),
            ),
          ],
        ),
        InfoNote(l.noEmergencyNote),
        Text(l.topCategories, style: context.text.titleMedium),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              for (final area in areas)
                _CategoryTile(
                  area: area,
                  selected: filter.areaIds.contains(area.id),
                  onTap: () => notifier.apply(
                    filter.withAreas(
                      filter.areaIds.contains(area.id) ? {} : {area.id},
                    ),
                  ),
                ),
            ],
          ),
        ),
        ActionButton(
          located ? l.usingLocation : l.nearMe,
          icon: LucideIcons.locateFixed,
          tone: located ? ActionTone.soft : ActionTone.outline,
          onPressed: _nearMe,
        ),
        if (blocked)
          HaqCard.column(
            title: l.locationOff,
            children: [
              Text(l.locationOffBody),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _chooseCity,
                    child: Text(l.chooseCity),
                  ),
                  if (_location == LocationResult.deniedForever)
                    OutlinedButton(
                      onPressed: ref.read(locationServiceProvider).openSettings,
                      child: Text(l.openSettings),
                    ),
                ],
              ),
            ],
          ),
        AsyncView(
          value: ref.watch(rankedLawyersProvider),
          loadingLabel: l.findingLawyers,
          onRetry: () {
            ref.invalidate(listedLawyersProvider);
            ref.invalidate(practiceAreasProvider);
          },
          builder: (ranked) => ranked.isEmpty
              ? MessageState(
                  icon: LucideIcons.userSearch,
                  title: l.noLawyers,
                  message: l.noLawyersBody,
                  action: OutlinedButton(
                    onPressed: () {
                      _search.clear();
                      notifier.apply(const LawyerFilter(availableOnly: false));
                    },
                    child: Text(l.clearFilters),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Text(
                      l.lawyersFound(ranked.length),
                      style: context.text.titleSmall,
                    ),
                    for (final item in ranked) LawyerCard(item),
                  ],
                ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.area,
    required this.selected,
    required this.onTap,
  });

  final PracticeArea area;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    return Semantics(
      button: true,
      selected: selected,
      child: PressScale(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 72,
            child: Column(
              spacing: 6,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: selected ? HaqColors.green : c.mint,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(switch (area.nameEn) {
                    'Property' => LucideIcons.house,
                    'Criminal' => LucideIcons.scale,
                    'Family' => LucideIcons.users,
                    'Labour' => LucideIcons.briefcase,
                    'Rights' => LucideIcons.shield,
                    'Tax' => LucideIcons.receiptText,
                    _ => LucideIcons.gavel,
                  }, color: selected ? Colors.white : c.onMint),
                ),
                Text(
                  area.name(urdu: context.isUrdu),
                  textAlign: TextAlign.center,
                  style: context.text.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Returns a city, an empty string for all cities, or null when dismissed.
Future<String?> pickCity(BuildContext context, {bool allowAll = true}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            if (allowAll)
              ListTile(
                title: Text(context.l10n.allCities),
                onTap: () => Navigator.pop(context, ''),
              ),
            for (final city in cityNames)
              ListTile(
                title: Text(city),
                onTap: () => Navigator.pop(context, city),
              ),
          ],
        ),
      ),
    );
