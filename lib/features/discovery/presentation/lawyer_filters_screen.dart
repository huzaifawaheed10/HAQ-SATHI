import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/platform/phone_location.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/lawyer_directory.dart';
import '../domain/lawyer_search.dart';
import 'lawyer_directory_provider.dart';
import 'lawyer_parts.dart';
import 'lawyer_search_controller.dart';

/// S15 Filter By. Nothing changes in the list before "Apply Filters".
class LawyerFiltersScreen extends ConsumerStatefulWidget {
  const LawyerFiltersScreen({super.key});

  @override
  ConsumerState<LawyerFiltersScreen> createState() =>
      _LawyerFiltersScreenState();
}

class _LawyerFiltersScreenState extends ConsumerState<LawyerFiltersScreen> {
  /// The fee goes in steps of Rs. 500 up to Rs. 5,000. The step after that is
  /// any fee.
  static const _feeStep = 50000;
  static const _anyFee = 11;

  late LawyerFilters _filters = ref.read(lawyerSearchProvider).filters;
  LocationProblem? _noPlace;

  void _set(LawyerFilters filters) => setState(() => _filters = filters);

  Future<void> _chooseDistance(int? km) async {
    setState(() => _noPlace = null);
    if (km != null && ref.read(lawyerSearchProvider).place == null) {
      final problem = await ref
          .read(lawyerSearchProvider.notifier)
          .nearMe(remember: false);
      if (!mounted) return;
      if (problem != null) {
        setState(() => _noPlace = problem);
        return;
      }
    }
    _set(_filters.copyWith(maximumKm: () => km));
  }

  Future<void> _turnOn() async {
    final problem = await ref
        .read(lawyerSearchProvider.notifier)
        .turnOn(remember: false);
    if (mounted) setState(() => _noPlace = problem);
  }

  void _apply() {
    ref.read(lawyerSearchProvider.notifier).apply(_filters);
    ref.read(savedFiltersProvider.notifier).keep(_filters);
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(nearbyLawyersPath);
    }
  }

  void _close() =>
      context.canPop() ? context.pop() : context.go(lawyerDirectoryPath);

  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final directory = ref.watch(lawyerDirectoryProvider(owner)).value;
    final categories = directory?.categories ?? const <PracticeCategory>[];
    final search = ref.watch(lawyerSearchProvider);
    final saved = ref.watch(savedFiltersProvider);
    final fee = _filters.maximumFeePaisa;

    Widget choices(String title, List<Widget> children) => HaqSection(
      title: title,
      gap: 6,
      child: Wrap(spacing: 8, runSpacing: 6, children: children),
    );
    final small = texts.bodySmall!.copyWith(color: p.mute);

    return EntryPage(
      title: text.directoryFilterTitle,
      head: directory == null
          ? const PageHead(scene: HeadScene.khyber)
          : PageHead(
              scene: HeadScene.khyber,
              sheetAt: 153,
              object: const HeadObject(
                'sliders',
                size: 133,
                top: 50.6,
                end: 10,
              ),
              bigSize: 22,
              big: text.filterMatches(
                searchLawyers(
                  directory.lawyers,
                  _filters,
                  from: search.place,
                ).length,
              ),
              live: true,
            ),
      long: true,
      action: Padding(
        padding: const EdgeInsetsDirectional.only(end: 10),
        child: IconButton(
          onPressed: _close,
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const Icon(HaqIcons.close),
        ),
      ),
      footer: _Footer(
        onReset: () => setState(() {
          _filters = const LawyerFilters();
          _noPlace = null;
        }),
        onApply: _apply,
      ),
      children: [
        HaqSection(
          title: text.directoryExperienceFilter,
          gap: 2,
          child: _InColumns([
            for (final range in ExperienceRange.values)
              HaqCheckRow(
                label: experienceLabel(text, range),
                value: _filters.experienceMask & range.bit != 0,
                onChanged: (_) => _set(
                  _filters.copyWith(
                    experienceMask: _filters.experienceMask ^ range.bit,
                  ),
                ),
              ),
          ]),
        ),
        choices(text.filterDistance, [
          for (final km in [...distanceChoices, null])
            HaqChoice(
              label: km == null ? text.filterAny : text.distanceKm('$km'),
              size: KeySize.choice,
              selected: _filters.maximumKm == km,
              onSelected: search.locating ? null : (_) => _chooseDistance(km),
            ),
        ]),
        if (search.locating)
          Text(text.nearbyLocating, style: small)
        else if (_noPlace != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                _noPlace == LocationProblem.notFound
                    ? text.nearbyNoPlace
                    : text.placeOffTitle.replaceAll('\n', ' '),
                style: small.copyWith(color: p.redText),
              ),
              if (_noPlace != LocationProblem.notFound)
                HaqSmallButton(text.placeOffTurnOn, onPressed: _turnOn),
            ],
          ),
        HaqSection(
          title: text.filterFee,
          gap: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Slider(
                value: fee == null
                    ? _anyFee.toDouble()
                    : (fee / _feeStep).clamp(0, _anyFee - 1).toDouble(),
                max: _anyFee.toDouble(),
                divisions: _anyFee,
                semanticFormatterCallback: (step) =>
                    _feeText(text, step.round()),
                onChanged: (step) => _set(
                  _filters.copyWith(
                    maximumFeePaisa: () => step.round() == _anyFee
                        ? null
                        : step.round() * _feeStep,
                  ),
                ),
              ),
              Row(
                spacing: 8,
                children: [
                  Text(text.portfolioFeeValue('0'), style: small),
                  Expanded(
                    child: Text(
                      _feeText(text, fee == null ? _anyFee : fee ~/ _feeStep),
                      textAlign: TextAlign.end,
                      style: small,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        choices(text.filterRating, [
          for (final rating in [null, ...ratingChoices])
            HaqChoice(
              label: switch (rating) {
                null => text.filterAny,
                _ when isUrduContext(context) => isolated('$rating+'),
                _ => '$rating+',
              },
              size: KeySize.choice,
              selected: _filters.minimumRating == rating,
              onSelected: (_) =>
                  _set(_filters.copyWith(minimumRating: () => rating)),
            ),
        ]),
        if (categories.isNotEmpty)
          choices(text.filterCategory, [
            for (final area in popularFirst(categories))
              HaqChoice(
                label: area.label(language),
                selected: _filters.categoryId == area.id,
                onSelected: (_) => _set(
                  _filters.copyWith(
                    categoryId: () =>
                        _filters.categoryId == area.id ? null : area.id,
                  ),
                ),
              ),
          ]),
        choices(text.filterLanguage, [
          for (final one in const [
            DirectoryLanguage.urdu,
            DirectoryLanguage.pashto,
            DirectoryLanguage.english,
          ])
            HaqChoice(
              label: languageLabel(text, one.code),
              size: KeySize.choice,
              selected: _filters.languageMask & one.bit != 0,
              onSelected: (_) => _set(
                _filters.copyWith(
                  languageMask: _filters.languageMask ^ one.bit,
                ),
              ),
            ),
        ]),
        Column(
          children: [
            HaqSwitchRow(
              label: text.directoryFreeOnly,
              value: _filters.freeOnly,
              onChanged: (on) => _set(_filters.copyWith(freeOnly: on)),
            ),
            HaqSwitchRow(
              label: text.filterAvailable,
              value: _filters.availableOnly,
              onChanged: (on) => _set(_filters.copyWith(availableOnly: on)),
            ),
          ],
        ),
        if (saved.isEmpty)
          HaqSection(
            title: text.filterSaved,
            gap: 6,
            child: Text(text.filterSavedNone, style: small),
          )
        else
          choices(text.filterSaved, [
            for (final one in saved)
              HaqChoice(
                label: filtersLabel(context, one, categories),
                selected: one == _filters,
                onSelected: (_) => _use(one),
              ),
          ]),
      ],
    );
  }

  /// A distance among saved filters needs the place of today.
  Future<void> _use(LawyerFilters filters) async {
    _set(filters.copyWith(maximumKm: () => null));
    if (filters.maximumKm != null) await _chooseDistance(filters.maximumKm);
  }

  static String _feeText(AppLocalizations text, int step) => step >= _anyFee
      ? text.filterFeeAny
      : text.filterFeeUpTo(
          NumberFormat.decimalPattern('en').format(step * _feeStep ~/ 100),
        );
}

/// Rows in two columns, or in one on a narrow phone and with large letters.
class _InColumns extends StatelessWidget {
  const _InColumns(this.rows);
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width < 360 || media.textScaler.scale(16) > 18) {
      return Column(children: rows);
    }
    final half = (rows.length / 2).ceil();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Expanded(child: Column(children: rows.sublist(0, half))),
        Expanded(child: Column(children: rows.sublist(half))),
      ],
    );
  }
}

/// The two buttons that stay at the bottom.
class _Footer extends StatelessWidget {
  const _Footer({required this.onReset, required this.onApply});
  final VoidCallback onReset;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        pageMargin(context),
        13,
        pageMargin(context),
        19,
      ),
      decoration: BoxDecoration(
        color: p.sheet,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: HaqKeyPair(
        OutlinedButton(
          style: haqKey(context, kind: KeyKind.quiet, size: KeySize.large),
          onPressed: onReset,
          child: Text(text.directoryReset, textAlign: TextAlign.center),
        ),
        FilledButton(
          style: haqKey(context, kind: KeyKind.main, size: KeySize.large),
          onPressed: onApply,
          child: Text(text.directoryFilterApply, textAlign: TextAlign.center),
        ),
        gap: 12,
      ),
    );
  }
}
