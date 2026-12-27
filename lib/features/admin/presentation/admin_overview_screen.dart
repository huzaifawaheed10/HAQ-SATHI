import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/router/visited_screens.dart';
import '../../../app/release_view.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/settings_card.dart';
import '../../../app/widgets/public_help_links.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/supabase_admin_overview_repository.dart';
import '../data/supabase_admin_review_repository.dart';
import '../domain/admin_overview.dart';
import 'admin_activity_list.dart';

/// Pending licence applications from the existing verification repository.
final pendingLawyerCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final admin = ref.watch(signedInUserProvider);
  if (admin == null) return 0;
  final items = await ref.read(adminReviewRepositoryProvider).pending(admin);
  return items.length;
}, retry: (_, _) => null);

/// The figures of the admin-only function, or null while the server does not
/// have it.
/// Rejected licence applications.
final rejectedLawyerCountProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  final admin = ref.watch(signedInUserProvider);
  if (admin == null) throw StateError('Session unavailable');
  return ref.read(adminReviewRepositoryProvider).rejectedCount(admin);
}, retry: (_, _) => null);

final overviewCountsProvider = FutureProvider.autoDispose<AdminOverviewCounts?>(
  (ref) async {
    final admin = ref.watch(signedInUserProvider);
    if (admin == null) throw StateError('Session unavailable');
    return ref.read(adminOverviewRepositoryProvider).counts(admin);
  },
  retry: (_, _) => null,
);

/// The articles that were opened most, or null while the server does not count.
final articleOpeningsProvider =
    FutureProvider.autoDispose<List<ArticleOpenings>?>((ref) async {
      final admin = ref.watch(signedInUserProvider);
      if (admin == null) throw StateError('Session unavailable');
      return ref.read(adminOverviewRepositoryProvider).articleOpenings(admin);
    }, retry: (_, _) => null);

enum _AdminTab { overview, licenses, reports, content }

/// S11 Admin Overview. Only figures with a real source are shown; the rest
/// state that they are not connected yet.
class AdminOverviewScreen extends ConsumerStatefulWidget {
  const AdminOverviewScreen({super.key});

  @override
  ConsumerState<AdminOverviewScreen> createState() =>
      _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends ConsumerState<AdminOverviewScreen> {
  _AdminTab _tab = _AdminTab.overview;

  /// The tabs opened in place of each other. Back goes through them, as it
  /// does through the bottom tabs of the other accounts.
  final _visited = VisitedScreens();

  void _show(_AdminTab tab) {
    _visited.opened(tab.name, isHome: tab == _AdminTab.overview);
    setState(() => _tab = tab);
  }

  void _showTabBefore() {
    final before = _visited.leave();
    setState(
      () => _tab = _AdminTab.values.asNameMap()[before] ?? _AdminTab.overview,
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(pendingLawyerCountProvider);
    ref.invalidate(rejectedLawyerCountProvider);
    ref.invalidate(recentActivityProvider);
    ref.invalidate(overviewCountsProvider);
    ref.invalidate(articleOpeningsProvider);
    // Errors are already shown per card; refresh only waits for the reloads.
    await Future.wait([
      ref.read(pendingLawyerCountProvider.future).then((_) {}, onError: (_) {}),
      ref
          .read(rejectedLawyerCountProvider.future)
          .then((_) {}, onError: (_) {}),
      ref.read(recentActivityProvider.future).then((_) {}, onError: (_) {}),
      ref.read(overviewCountsProvider.future).then((_) {}, onError: (_) {}),
      ref.read(articleOpeningsProvider.future).then((_) {}, onError: (_) {}),
    ]);
  }

  /// Opens a screen over this one, so that Back returns to the same tab. An
  /// action taken there changes the figures here.
  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final pending = ref.watch(pendingLawyerCountProvider);
    final rejected = ref.watch(rejectedLawyerCountProvider);
    final counts = ref.watch(overviewCountsProvider);
    final openings = ref.watch(articleOpeningsProvider);
    final title = ur ? 'ایڈمن کنسول' : 'Admin Console';
    final tabLabels = {
      _AdminTab.overview: ur ? 'جائزہ' : 'Overview',
      _AdminTab.licenses: ur ? 'لائسنس' : 'Licenses',
      _AdminTab.reports: ur ? 'رپورٹس' : 'Reports',
      // Nothing works behind this one yet.
      if (ref.watch(showUnfinishedProvider))
        _AdminTab.content: ur ? 'مواد' : 'Content',
    };

    return RefreshIndicator(
      onRefresh: _refresh,
      child: EntryPage(
        title: title,
        compactHeader: true,
        brandedAppBar: true,
        header: EntryScreenHeader.neutral(title: title, pill: null),
        backInside: _tab == _AdminTab.overview ? null : _showTabBefore,
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: Text(AppLocalizations.of(context).settingsTitle),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => const SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: SettingsCard(),
                ),
              ),
            ),
          ),
          SegmentedButton<_AdminTab>(
            showSelectedIcon: false,
            segments: [
              for (final MapEntry(key: tab, value: label) in tabLabels.entries)
                ButtonSegment(
                  value: tab,
                  label: _SegmentLabel(label, all: tabLabels.values),
                ),
            ],
            selected: {_tab},
            onSelectionChanged: (selection) => _show(selection.first),
          ),
          const SizedBox(height: 16),
          if (switch (_tab) {
            _AdminTab.overview =>
              _failed(pending) ||
                  _failed(rejected) ||
                  _failed(counts) ||
                  _failed(openings),
            _AdminTab.licenses => _failed(pending),
            _AdminTab.reports || _AdminTab.content => false,
          }) ...[
            HaqActionNotice(
              message: ur
                  ? 'کچھ اعداد لوڈ نہیں ہو سکے۔ کنکشن دیکھیں اور دوبارہ کوشش کریں۔'
                  : 'Some figures could not be loaded. Check your connection and try again.',
              actionLabel: AppLocalizations.of(context).retry,
              onAction: _refresh,
            ),
            const SizedBox(height: 16),
          ],
          switch (_tab) {
            _AdminTab.overview => _OverviewTab(
              ur: ur,
              pending: pending,
              rejected: rejected,
              counts: counts,
              openings: openings,
            ),
            _AdminTab.licenses => _LicensesTab(
              ur: ur,
              pending: pending,
              onOpen: () => _open(adminReviewPath),
            ),
            _AdminTab.reports => _ReportsTab(
              ur: ur,
              onOpen: () => _open(adminReportsPath),
            ),
            _AdminTab.content => _ContentTab(ur: ur),
          },
          if (_tab == _AdminTab.overview) ...[
            const SizedBox(height: 16),
            const PublicHelpLinks(),
          ],
        ],
      ),
    );
  }
}

bool _failed(AsyncValue<Object?> figure) =>
    figure.hasError && !figure.isLoading;

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.ur,
    required this.pending,
    required this.rejected,
    required this.counts,
    required this.openings,
  });
  final bool ur;
  final AsyncValue<int> pending;
  final AsyncValue<int> rejected;
  final AsyncValue<AdminOverviewCounts?> counts;
  final AsyncValue<List<ArticleOpenings>?> openings;

  /// A card with one of the figures in [counts].
  Widget _count(String label, int Function(AdminOverviewCounts counts) of) =>
      _FigureCard(
        label: label,
        value: counts,
        figure: (counts) => _Number(of(counts)),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _FigureCard(
                  label: ur ? 'زیرِ جائزہ وکلا' : 'Lawyers pending',
                  value: pending,
                  figure: _Number.new,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _count(
                  ur ? 'کھلی رپورٹس' : 'Open reports',
                  (counts) => counts.openReports,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _count(
                  ur ? 'تصدیق شدہ وکلا' : 'Verified lawyers',
                  (counts) => counts.verifiedLawyers,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _FigureCard(
                  label: ur ? 'مسترد وکلا' : 'Rejected lawyers',
                  value: rejected,
                  figure: _Number.new,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _FigureCard(
          label: ur
              ? 'شہر کے لحاظ سے تصدیق شدہ وکلا'
              : 'Verified lawyers by city',
          value: counts,
          figure: (counts) => _CityBars(cities: counts.lawyersByCity, ur: ur),
        ),
        const SizedBox(height: 12),
        _FigureCard(
          label: ur ? 'درخواستیں بذریعہ حیثیت' : 'Requests by status',
          value: counts,
          figure: (counts) => Column(
            children: [
              for (final MapEntry(key: status, value: requests)
                  in counts.requestsByStatus.entries)
                _CountRow(label: _statusLabel(status, ur), count: requests),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _FigureCard(
          label: ur
              ? 'سب سے زیادہ کھولے گئے آرٹیکل، گزشتہ 30 دن'
              : 'Most opened articles, last 30 days',
          value: openings,
          figure: (openings) => openings.isEmpty
              ? Text(
                  ur
                      ? 'ابھی کوئی آرٹیکل پانچ بار نہیں کھولا گیا۔'
                      : 'No article has been opened five times yet.',
                )
              : Column(
                  children: [
                    for (final row in openings)
                      _CountRow(
                        label: ur
                            ? 'آرٹیکل ${isolated(row.article)}'
                            : 'Article ${row.article}',
                        count: row.openings,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        Text(
          ur ? 'حالیہ سرگرمی' : 'Recent activity',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const AdminActivityList(),
      ],
    );
  }
}

String _statusLabel(RequestStatus status, bool ur) => switch (status) {
  RequestStatus.sent => ur ? 'بھیجی گئی' : 'Sent',
  RequestStatus.accepted => ur ? 'قبول شدہ' : 'Accepted',
  RequestStatus.declined => ur ? 'مسترد' : 'Declined',
  RequestStatus.cancelled => ur ? 'منسوخ' : 'Cancelled',
};

/// A figure under its label. A null value means that the server cannot give
/// it yet, which is not an error.
class _FigureCard<T extends Object> extends ConsumerWidget {
  const _FigureCard({
    required this.label,
    required this.value,
    required this.figure,
  });
  final String label;
  final AsyncValue<T?> value;
  final Widget Function(T value) figure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A figure the server cannot give is left out of a release.
    if (!ref.watch(showUnfinishedProvider) &&
        value.hasValue &&
        value.value == null) {
      return const SizedBox.shrink();
    }
    final ur = isUrduContext(context);
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          value.when(
            // After a failure the next try shows progress.
            skipLoadingOnRefresh: !value.hasError,
            loading: () => const SizedBox(
              height: 28,
              width: 28,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            error: (_, _) => Text(ur ? 'لوڈ نہیں ہو سکا' : 'Could not load'),
            data: (value) =>
                value == null ? const HaqNotConnectedNote() : figure(value),
          ),
        ],
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number(this.count);
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      '$count',
      style: theme.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        color: theme.colorScheme.primary,
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({required this.label, required this.count});
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 12),
      Text(
        '$count',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    ],
  );
}

/// Each city with its lawyers and a bar, which is full for the city with the
/// most.
class _CityBars extends StatelessWidget {
  const _CityBars({required this.cities, required this.ur});
  final List<({String? city, int lawyers})> cities;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    if (cities.isEmpty) return const _Number(0);
    final palette = HaqPalette.of(context);
    final most = cities.map((city) => city.lawyers).reduce(math.max);
    return Column(
      spacing: 8,
      children: [
        for (final (:city, :lawyers) in cities)
          Column(
            spacing: 4,
            children: [
              _CountRow(
                label: city != null
                    ? cityLabel(city, urdu: ur)
                    : (ur ? 'شہر منتخب نہیں' : 'No city set'),
                count: lawyers,
              ),
              // The number above says the same.
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: lawyers / most,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  color: palette.green,
                  backgroundColor: palette.mint,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Keeps a segment label on one line. It shrinks to fit rather than breaking
/// a word across lines. Each label is laid out as wide as the widest of
/// [all], so on a narrow screen every label shrinks by the same amount and
/// the four keep one text size, as in the design.
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text, {required this.all});
  final String text;
  final Iterable<String> all;

  @override
  Widget build(BuildContext context) {
    // The style Text itself would use here, so the widths match its own.
    var style = DefaultTextStyle.of(context).style;
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final locale = Localizations.maybeLocaleOf(context);
    var widest = 0.0;
    for (final label in all) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style, locale: locale),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
        locale: locale,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: widest.ceilToDouble(),
        child: Text(
          text,
          softWrap: false,
          maxLines: 1,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// A figure the design shows but no backend source exists for yet.
class _LicensesTab extends StatelessWidget {
  const _LicensesTab({
    required this.ur,
    required this.pending,
    required this.onOpen,
  });
  final bool ur;
  final AsyncValue<int> pending;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      EntryCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ur ? 'لائسنس کی تصدیق' : 'Licence verification',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              pending.when(
                data: AppLocalizations.of(context).adminApplicationsPending,
                error: (_, _) => ur ? 'لوڈ نہیں ہو سکا' : 'Could not load',
                loading: () =>
                    ur ? 'درخواستیں لوڈ ہو رہی ہیں' : 'Loading applications',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: onOpen,
        child: Text(ur ? 'لائسنس جائزہ کھولیں' : 'Open licence review'),
      ),
    ],
  );
}

class _ReportsTab extends StatelessWidget {
  const _ReportsTab({required this.ur, required this.onOpen});
  final bool ur;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      EntryCard(
        child: Text(
          ur
              ? 'شہریوں کی رپورٹس دیکھیں۔ آپ رپورٹ خارج کر سکتے ہیں یا وکیل کو معطل کر سکتے ہیں۔'
              : 'See reports from citizens. You can dismiss a report or suspend the lawyer.',
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: onOpen,
        child: Text(ur ? 'رپورٹس کھولیں' : 'Open reports'),
      ),
    ],
  );
}

class _ContentTab extends StatelessWidget {
  const _ContentTab({required this.ur});
  final bool ur;

  @override
  Widget build(BuildContext context) => EntryCard(
    child: Row(
      children: [
        Expanded(
          child: Text(
            ur
                ? 'مواد کا جائزہ ابھی منسلک نہیں۔'
                : 'Content review is not connected yet.',
          ),
        ),
        const HaqNotConnectedNote(),
      ],
    ),
  );
}
