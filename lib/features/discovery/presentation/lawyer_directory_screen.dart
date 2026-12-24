import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/city_field.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../profile/presentation/citizen_profile_controller.dart';
import '../domain/lawyer_directory.dart';
import 'discovery_style.dart';
import 'lawyer_directory_provider.dart';
import 'local_city_preview.dart';

class LawyerDirectoryScreen extends ConsumerWidget {
  const LawyerDirectoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    return _DirectoryView(key: ValueKey(owner), owner: owner);
  }
}

class _DirectoryView extends ConsumerStatefulWidget {
  const _DirectoryView({super.key, required this.owner});
  final String owner;
  @override
  ConsumerState<_DirectoryView> createState() => _DirectoryViewState();
}

class _DirectoryViewState extends ConsumerState<_DirectoryView> {
  final name = TextEditingController();
  final city = TextEditingController();
  final fee = TextEditingController();

  /// Only for the order of this list. The profile keeps its own city.
  final chosenCity = TextEditingController();
  DirectoryQuery query = initialDirectoryQuery;
  Timer? _typingDelay;
  Timer? _cityDelay;

  @override
  void initState() {
    super.initState();
    chosenCity.text = ref.read(chosenCityProvider(widget.owner));
  }

  @override
  void dispose() {
    _typingDelay?.cancel();
    _cityDelay?.cancel();
    name.dispose();
    city.dispose();
    fee.dispose();
    chosenCity.dispose();
    super.dispose();
  }

  void _chooseCityWhenTyped() {
    _cityDelay?.cancel();
    _cityDelay = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        ref
            .read(chosenCityProvider(widget.owner).notifier)
            .choose(chosenCity.text);
      }
    });
  }

  void _search(
    int? categoryId, {
    int? experienceMask,
    int? languageMask,
    bool? freeOnly,
    bool unfocus = true,
  }) {
    if (unfocus) FocusScope.of(context).unfocus();
    setState(
      () => query = (
        name: name.text.trim(),
        city: city.text.trim(),
        categoryId: categoryId,
        maximumFeePaisa: directoryFeePaisa(fee.text),
        experienceMask: experienceMask ?? query.experienceMask,
        languageMask: languageMask ?? query.languageMask,
        freeOnly: freeOnly ?? query.freeOnly,
        offset: 0,
      ),
    );
    ref.invalidate(
      lawyerDirectoryProvider((owner: widget.owner, query: query)),
    );
  }

  void _searchAsYouType(String _) {
    _typingDelay?.cancel();
    _typingDelay = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _search(query.categoryId, unfocus: false);
    });
  }

  Future<void> _showFilters(List<PracticeCategory> categories) async {
    final result =
        await showModalBottomSheet<
          ({
            String city,
            String fee,
            int? categoryId,
            int experienceMask,
            int languageMask,
            bool freeOnly,
          })
        >(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _DirectoryFilters(
            initialCity: city.text,
            initialFee: fee.text,
            initialCategory: query.categoryId,
            initialExperience: query.experienceMask,
            initialLanguages: query.languageMask,
            initialFreeOnly: query.freeOnly,
            categories: categories,
          ),
        );
    if (!mounted || result == null) return;
    city.text = result.city;
    fee.text = result.fee;
    _search(
      result.categoryId,
      experienceMask: result.experienceMask,
      languageMask: result.languageMask,
      freeOnly: result.freeOnly,
    );
  }

  void _page(int offset) => setState(
    () => query = (
      name: query.name,
      city: query.city,
      categoryId: query.categoryId,
      maximumFeePaisa: query.maximumFeePaisa,
      experienceMask: query.experienceMask,
      languageMask: query.languageMask,
      freeOnly: query.freeOnly,
      offset: offset,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final provider = lawyerDirectoryProvider((
      owner: widget.owner,
      query: query,
    ));
    final state = ref.watch(provider);
    final page = state.isLoading || state.hasError ? null : state.value;
    final profileState = ref.watch(citizenProfileControllerProvider);
    final savedCity = switch (profileState) {
      ProfileReady(:final profile) => profile.city?.trim() ?? '',
      _ => '',
    };
    final homeCity = savedCity.isNotEmpty
        ? savedCity
        : ref.watch(chosenCityProvider(widget.owner));
    final hasHomeCity = homeCity.isNotEmpty;
    final ur = isUrduContext(context);
    return EntryPage(
      compactHeader: true,
      title: text.directoryTitle,
      brandedAppBar: true,
      showBackButton: false,
      header: EntryScreenHeader.neutral(
        title: text.directoryTitle,
        pill: switch (profileState) {
          ProfileReady() =>
            hasHomeCity
                ? cityLabel(homeCity, urdu: ur)
                : (ur ? 'شہر منتخب نہیں' : 'No city set'),
          _ => null,
        },
      ),
      bottomNavigationBar: const CitizenDiscoveryNavigation(),
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: name,
                maxLength: 120,
                textInputAction: TextInputAction.search,
                onChanged: _searchAsYouType,
                onFieldSubmitted: (_) {
                  _typingDelay?.cancel();
                  _search(query.categoryId);
                },
                decoration: InputDecoration(
                  // Not in the design, and it pushed the filter button down.
                  counterText: '',
                  label: FieldLabel(text.directorySearch),
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            IconButton(
              onPressed: () => _showFilters(page?.categories ?? const []),
              tooltip: text.directoryFilterTitle,
              icon: const Icon(Icons.tune),
            ),
          ],
        ),
        const SizedBox(height: 8),
        EntryCard(child: Text(text.directoryIntro)),
        const SizedBox(height: 12),
        if (profileState is ProfileReady && savedCity.isEmpty) ...[
          CityField(
            controller: chosenCity,
            label: ur ? 'اپنا شہر منتخب کریں' : 'Choose your city',
            maxLength: 120,
            onChanged: _chooseCityWhenTyped,
          ),
          const SizedBox(height: 12),
        ],
        if (state.isLoading) ...[
          // Design frame S23: placeholder lawyer cards and a note while the
          // directory loads.
          Text(
            text.directoryLoading,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: HaqPalette.of(context).mute,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _Pulse(
            child: Column(
              children: [
                for (var i = 0; i < 5; i++)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: _LawyerCardPlaceholder(),
                  ),
              ],
            ),
          ),
          const _LoadingNote(),
        ] else if (state.hasError) ...[
          EntryCard(child: Text(text.directoryError)),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => ref.invalidate(provider),
            child: Text(text.retry),
          ),
        ] else if (page != null) ...[
          if (page.categories.isNotEmpty) ...[
            Text(
              text.directoryCategories,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: Text(text.directoryAll),
                  selected: query.categoryId == null,
                  onSelected: (_) => _search(null),
                ),
                for (final category in page.categories)
                  ChoiceChip(
                    label: Text(category.label(language)),
                    selected: query.categoryId == category.id,
                    onSelected: (_) => _search(category.id),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Text(
            text.directoryAvailable,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (hasHomeCity &&
              query.city.isEmpty &&
              page.lawyers.any((lawyer) => sameCity(lawyer.city, homeCity)))
            Text(
              ur
                  ? '${isolated(cityLabel(homeCity, urdu: true))} کے وکلا پہلے دکھائے جاتے ہیں۔'
                  : 'Lawyers in ${isolated(cityLabel(homeCity, urdu: false))} appear first.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (page.lawyers.isEmpty) ...[
            const SizedBox(height: 8),
            EntryCard(child: Text(text.directoryEmpty)),
          ],
          for (final lawyer in page.lawyers) ...[
            const SizedBox(height: 8),
            _LawyerCard(lawyer: lawyer),
          ],
          if (query.offset > 0 || page.hasMore) const SizedBox(height: 8),
          if (query.offset > 0)
            OutlinedButton(
              onPressed: () => _page(query.offset - directoryPageSize),
              child: Text(text.directoryPrevious),
            ),
          if (page.hasMore)
            OutlinedButton(
              onPressed: () => _page(query.offset + directoryPageSize),
              child: Text(text.directoryNext),
            ),
        ],
      ],
    );
  }
}

/// A lawyer card's shape with no content (design frame S23).
class _LawyerCardPlaceholder extends StatelessWidget {
  const _LawyerCardPlaceholder();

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
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(0.75, 10),
                  const SizedBox(height: 8),
                  bar(0.5, 8),
                ],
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

/// The frame's mint note under the placeholders.
class _LoadingNote extends StatelessWidget {
  const _LoadingNote();

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.mint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        ur
            ? 'عموماً چند سیکنڈ لگتے ہیں۔ انتظار کے دوران آپ اپنے حقوق پڑھ سکتے ہیں۔'
            : 'This usually takes a few seconds. You can still read your rights while you wait.',
        style: TextStyle(color: p.green, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _DirectoryFilters extends StatefulWidget {
  const _DirectoryFilters({
    required this.initialCity,
    required this.initialFee,
    required this.initialCategory,
    required this.initialExperience,
    required this.initialLanguages,
    required this.initialFreeOnly,
    required this.categories,
  });
  final String initialCity;
  final String initialFee;
  final int? initialCategory;
  final int initialExperience;
  final int initialLanguages;
  final bool initialFreeOnly;
  final List<PracticeCategory> categories;
  @override
  State<_DirectoryFilters> createState() => _DirectoryFiltersState();
}

class _DirectoryFiltersState extends State<_DirectoryFilters> {
  final form = GlobalKey<FormState>();
  late final city = TextEditingController(text: widget.initialCity);

  /// A new field after a reset, so that an open "Other city" closes too.
  int resets = 0;
  late final fee = TextEditingController(text: widget.initialFee);
  late int? categoryId = widget.initialCategory;
  late int experienceMask = widget.initialExperience;
  late int languageMask = widget.initialLanguages;
  late bool freeOnly = widget.initialFreeOnly;
  @override
  void dispose() {
    city.dispose();
    fee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        text.directoryFilterTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Text(
                  text.directoryExperienceFilter,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                for (final range in ExperienceRange.values)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(switch (range) {
                      ExperienceRange.underOne =>
                        text.directoryExperienceUnderOne,
                      ExperienceRange.oneToFour =>
                        text.directoryExperienceOneToFour,
                      ExperienceRange.fiveToNine =>
                        text.directoryExperienceFiveToNine,
                      ExperienceRange.tenToFourteen =>
                        text.directoryExperienceTenToFourteen,
                      ExperienceRange.fifteenToNineteen =>
                        text.directoryExperienceFifteenToNineteen,
                      ExperienceRange.twentyPlus =>
                        text.directoryExperienceTwentyPlus,
                    }),
                    value: experienceMask & range.bit != 0,
                    onChanged: (checked) => setState(() {
                      if (checked == true) {
                        experienceMask |= range.bit;
                      } else {
                        experienceMask &= ~range.bit;
                      }
                    }),
                  ),
                CityField(
                  key: ValueKey(resets),
                  controller: city,
                  label: text.directoryCity,
                  maxLength: 120,
                ),
                const SizedBox(height: 8),
                const LocalCityPreview(),
                const SizedBox(height: 12),
                TextFormField(
                  controller: fee,
                  maxLength: 9,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    label: FieldLabel(text.directoryMaximumFee),
                    border: const OutlineInputBorder(),
                    errorMaxLines: 3,
                  ),
                  validator: (value) =>
                      value == null ||
                          value.trim().isEmpty ||
                          directoryFeePaisa(value) != null
                      ? null
                      : text.directoryInvalidFee,
                ),
                if (widget.categories.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(text.directoryCategories),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(text.directoryAll),
                        selected: categoryId == null,
                        onSelected: (_) => setState(() => categoryId = null),
                      ),
                      for (final category in widget.categories)
                        ChoiceChip(
                          label: Text(
                            category.label(
                              Localizations.localeOf(context).languageCode,
                            ),
                          ),
                          selected: categoryId == category.id,
                          onSelected: (_) =>
                              setState(() => categoryId = category.id),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  text.directoryLanguages,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final language in DirectoryLanguage.values)
                      FilterChip(
                        label: Text(switch (language) {
                          DirectoryLanguage.english => text.directoryEnglish,
                          DirectoryLanguage.urdu => text.directoryUrdu,
                          DirectoryLanguage.pashto => text.directoryPashto,
                        }),
                        selected: languageMask & language.bit != 0,
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            languageMask |= language.bit;
                          } else {
                            languageMask &= ~language.bit;
                          }
                        }),
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(text.directoryFreeOnly),
                  value: freeOnly,
                  onChanged: (value) => setState(() => freeOnly = value),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          form.currentState?.reset();
                          city.clear();
                          fee.clear();
                          setState(() {
                            resets++;
                            categoryId = null;
                            experienceMask = 0;
                            languageMask = 0;
                            freeOnly = false;
                          });
                        },
                        child: Text(text.directoryReset),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          if (form.currentState?.validate() != true) return;
                          Navigator.pop(context, (
                            city: city.text,
                            fee: fee.text,
                            categoryId: categoryId,
                            experienceMask: experienceMask,
                            languageMask: languageMask,
                            freeOnly: freeOnly,
                          ));
                        },
                        child: Text(text.directoryFilterApply),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LawyerCard extends StatelessWidget {
  const _LawyerCard({required this.lawyer});
  final DirectoryLawyer lawyer;
  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final name = lawyer.name?.trim();
    final categories = lawyer.categories
        .map((item) => item.label(Localizations.localeOf(context).languageCode))
        .join(' · ');
    final money = NumberFormat.decimalPattern(locale)
        .format(lawyer.feePaisa / 100);
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DiscoveryStyle.initials(context, name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name == null || name.isEmpty
                          ? text.directoryUnnamed
                          : name,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if (categories.isNotEmpty) Text(categories),
                    if (lawyer.city?.trim().isNotEmpty == true)
                      Text(
                        cityLabel(lawyer.city!, urdu: isUrduContext(context)),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(text.directoryExperience(lawyer.experienceYears)),
          Text(text.directoryFee(money)),
          if (lawyer.proBono)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: DiscoveryStyle.badge(context, text.directoryProBono),
            ),
          if (lawyer.languages.isNotEmpty)
            Text(
              '${text.directoryLanguages}: ${lawyer.languages.map((code) => switch (code) {
                'en' => text.directoryEnglish,
                'ur' => text.directoryUrdu,
                'ps' => text.directoryPashto,
                _ => code,
              }).join(', ')}',
            ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => context.push(
              '$lawyerDirectoryPath/${Uri.encodeComponent(lawyer.id)}',
            ),
            child: Text(text.portfolioOpen),
          ),
        ],
      ),
    );
  }
}
