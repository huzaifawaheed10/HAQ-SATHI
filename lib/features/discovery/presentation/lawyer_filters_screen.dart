import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/platform/phone_location.dart';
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

    Widget label(String text) =>
        Text(text, style: texts.labelMedium!.copyWith(color: p.mute));
    Widget choices(String title, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label(title),
        Wrap(spacing: 8, children: children),
      ],
    );

    return EntryPage(
      title: text.directoryFilterTitle,
      showBackButton: false,
      action: IconButton(
        onPressed: _close,
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        icon: Icon(Icons.close_rounded, color: p.mute),
      ),
      gap: 8,
      footer: _Footer(
        onReset: () => setState(() {
          _filters = const LawyerFilters();
          _noPlace = null;
        }),
        onApply: _apply,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label(text.directoryExperienceFilter),
            for (final range in ExperienceRange.values)
              _Check(
                experienceLabel(text, range),
                checked: _filters.experienceMask & range.bit != 0,
                onTap: () => _set(
                  _filters.copyWith(
                    experienceMask: _filters.experienceMask ^ range.bit,
                  ),
                ),
              ),
          ],
        ),
        choices(text.filterDistance, [
          for (final km in [...distanceChoices, null])
            HaqChoice(
              label: km == null ? text.filterAny : text.distanceKm('$km'),
              selected: _filters.maximumKm == km,
              soft: true,
              onSelected: search.locating ? null : (_) => _chooseDistance(km),
            ),
        ]),
        if (search.locating)
          Text(
            text.nearbyLocating,
            style: texts.bodySmall!.copyWith(color: p.mute),
          )
        else if (_noPlace != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  _noPlace == LocationProblem.notFound
                      ? text.nearbyNoPlace
                      : text.placeOffTitle,
                  style: texts.bodySmall!.copyWith(color: p.redInk),
                ),
              ),
              if (_noPlace != LocationProblem.notFound) ...[
                const SizedBox(width: 8),
                HaqSmallButton(text.placeOffTurnOn, onPressed: _turnOn),
              ],
            ],
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label(text.filterFee),
            SliderTheme(
              data: SliderThemeData(
                trackHeight: 6,
                inactiveTrackColor: p.line,
                tickMarkShape: SliderTickMarkShape.noTickMark,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Slider(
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
            ),
            Row(
              children: [
                Text(
                  text.portfolioFeeValue('0'),
                  style: texts.bodySmall!.copyWith(color: p.mute),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _feeText(text, fee == null ? _anyFee : fee ~/ _feeStep),
                    textAlign: TextAlign.end,
                    style: texts.bodySmall!.copyWith(color: p.mute),
                  ),
                ),
              ],
            ),
          ],
        ),
        choices(text.filterRating, [
          for (final rating in [null, ...ratingChoices])
            HaqChoice(
              label: rating == null ? text.filterAny : '$rating+',
              selected: _filters.minimumRating == rating,
              soft: true,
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
                soft: true,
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
              selected: _filters.languageMask & one.bit != 0,
              soft: true,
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
        if (directory != null)
          Semantics(
            liveRegion: true,
            child: HaqNote(
              text.filterMatches(
                searchLawyers(
                  directory.lawyers,
                  _filters,
                  from: search.place,
                ).length,
              ),
            ),
          ),
        EntryCard(
          title: text.filterSaved,
          tight: saved.isNotEmpty,
          child: saved.isEmpty
              ? Text(
                  text.filterSavedNone,
                  style: texts.bodySmall!.copyWith(color: p.mute),
                )
              : Wrap(
                  spacing: 8,
                  children: [
                    for (final one in saved)
                      HaqChoice(
                        label: filtersLabel(context, one, categories),
                        selected: one == _filters,
                        soft: true,
                        onSelected: (_) => _use(one),
                      ),
                  ],
                ),
        ),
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

class _Check extends StatelessWidget {
  const _Check(this.label, {required this.checked, required this.onTap});
  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return MergeSemantics(
      child: Semantics(
        checked: checked,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              spacing: 10,
              children: [
                Icon(
                  checked
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 22,
                  color: checked ? p.green : p.mute,
                ),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: onReset,
              child: Text(text.directoryReset),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              onPressed: onApply,
              child: Text(text.directoryFilterApply),
            ),
          ),
        ],
      ),
    );
  }
}
