import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/haq_spine.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/network/look_again.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../rights/data/bundled_rights_content_repository.dart';
import '../data/supabase_admin_overview_repository.dart';
import '../data/supabase_admin_review_repository.dart';
import '../domain/admin_overview.dart';
import 'admin_page.dart';

/// The licence applications that wait for a decision.
final pendingLawyerCountProvider = FutureProvider.autoDispose<int>((ref) async {
  lookAgain(ref);
  final admin = ref.watch(signedInUserProvider);
  if (admin == null) throw StateError('Session unavailable');
  final items = await ref.read(adminReviewRepositoryProvider).pending(admin);
  return items.length;
}, retry: (_, _) => null);

final overviewCountsProvider = FutureProvider.autoDispose<AdminOverviewCounts>((
  ref,
) async {
  lookAgain(ref);
  final admin = ref.watch(signedInUserProvider);
  if (admin == null) throw StateError('Session unavailable');
  return ref.read(adminOverviewRepositoryProvider).counts(admin);
}, retry: (_, _) => null);

/// The articles that questions led to most, each with its title.
final searchedArticlesProvider =
    FutureProvider.autoDispose<
      List<({String number, String? title, int searches})>
    >((ref) async {
      final admin = ref.watch(signedInUserProvider);
      if (admin == null) throw StateError('Session unavailable');
      final searched = await ref
          .read(adminOverviewRepositoryProvider)
          .searchedArticles(admin);
      final titles = {
        for (final article
            in await ref.read(rightsContentRepositoryProvider).articles())
          article.no: article.title,
      };
      return [
        for (final (:article, :searches) in searched)
          (number: article, title: titles[article], searches: searches),
      ];
    }, retry: (_, _) => null);

/// S11 Admin Overview. Counts only: no names and no questions.
class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(pendingLawyerCountProvider);
    ref.invalidate(overviewCountsProvider);
    ref.invalidate(searchedArticlesProvider);
    // Each card shows its own failure; this only waits for the answers.
    void ignore(Object? _) {}
    await Future.wait([
      ref.read(pendingLawyerCountProvider.future).then(ignore, onError: (_) {}),
      ref.read(overviewCountsProvider.future).then(ignore, onError: (_) {}),
      ref.read(searchedArticlesProvider.future).then(ignore, onError: (_) {}),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final pending = ref.watch(pendingLawyerCountProvider);
    final counts = ref.watch(overviewCountsProvider);
    final searched = ref.watch(searchedArticlesProvider);
    HaqMetric tile(String label, int Function(AdminOverviewCounts) of) =>
        HaqMetric(label: label, value: _shown(counts.whenData(of)));

    return AdminPage(
      tab: AdminTab.overview,
      onRefresh: () => _refresh(ref),
      head: PageHead(
        scene: HeadScene.khyber,
        sheetAt: 175,
        object: const HeadObject(
          'stamp',
          size: 145,
          top: 62.6,
          end: 2,
          // Above the paper, beside the handle.
          air: 52,
        ),
        big: switch (pending) {
          AsyncData(:final value) => text.adminToReview(value),
          _ => _shown(pending),
        },
        child: HaqSmallButton(
          text.adminOpenQueue,
          onPressed: () =>
              unawaited(LeaveScope.openTab(context, AdminTab.lawyers.path)),
        ),
      ),
      children: [
        if (_failed(pending) || _failed(counts) || _failed(searched))
          HaqActionNotice(
            message: ur
                ? 'کچھ اعداد لوڈ نہیں ہو سکے۔ کنکشن دیکھیں اور دوبارہ کوشش کریں۔'
                : 'Some figures could not be loaded. Check your connection and try again.',
            actionLabel: text.retry,
            onAction: () => _refresh(ref),
          ),
        HaqNumbers([
          tile(
            ur ? 'تصدیق شدہ وکلا' : 'Verified lawyers',
            (counts) => counts.verifiedLawyers,
          ),
          tile(ur ? 'کھلی رپورٹس' : 'Open reports', (c) => c.openReports),
          tile(text.adminQuestions, (counts) => counts.questionsAsked),
        ]),
        const HaqLine(),
        _Figures(
          title: ur
              ? 'شہر کے لحاظ سے تصدیق شدہ وکلا'
              : 'Verified lawyers by city',
          value: counts,
          figure: (counts) => _Bars([
            for (final (:city, :lawyers) in counts.lawyersByCity)
              (
                city != null
                    ? cityLabel(city, urdu: ur)
                    : (ur ? 'شہر منتخب نہیں' : 'No city set'),
                lawyers,
              ),
          ]),
        ),
        _Figures(
          title: text.adminSearched,
          value: searched,
          figure: (articles) => articles.isEmpty
              ? Text(text.adminSearchedNone)
              : Column(
                  spacing: 8,
                  children: [
                    for (final (:number, :title, :searches) in articles)
                      _Searched(number, title, searches),
                  ],
                ),
        ),
        _Figures(
          title: ur ? 'درخواستیں بذریعہ حیثیت' : 'Requests by status',
          value: counts,
          figure: (counts) => _Bars([
            for (final MapEntry(key: status, value: requests)
                in counts.requestsByStatus.entries)
              (_statusLabel(status, ur), requests),
          ]),
        ),
        _Figures(
          title: text.adminQuestions,
          value: counts,
          gap: 2,
          figure: (counts) => HaqRows([
            HaqFact(text.adminQuestionsTotal, '${counts.questionsAsked}'),
            HaqFact(text.adminQuestionsWeek, '${counts.questionsThisWeek}'),
          ]),
        ),
      ],
    );
  }
}

String _shown(AsyncValue<int> count) => switch (count) {
  AsyncData(:final value) => '$value',
  AsyncError() => '–',
  _ => '…',
};

String _own(String value, bool ur) => ur ? isolated(value) : value;

bool _failed(AsyncValue<Object?> figure) =>
    figure.hasError && !figure.isLoading;

String _statusLabel(RequestStatus status, bool ur) => switch (status) {
  RequestStatus.sent => ur ? 'بھیجی گئی' : 'Sent',
  RequestStatus.accepted => ur ? 'قبول شدہ' : 'Accepted',
  RequestStatus.declined => ur ? 'مسترد' : 'Declined',
  RequestStatus.cancelled => ur ? 'منسوخ' : 'Cancelled',
};

/// Figures under their title.
class _Figures<T> extends StatelessWidget {
  const _Figures({
    required this.title,
    required this.value,
    this.gap = 9,
    required this.figure,
  });
  final String title;
  final AsyncValue<T> value;
  final double gap;
  final Widget Function(T value) figure;

  @override
  Widget build(BuildContext context) => HaqSection(
    title: title,
    gap: gap,
    child: value.when(
      // After a failure the next try shows progress.
      skipLoadingOnRefresh: !value.hasError,
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => Text(AppLocalizations.of(context).notLoaded),
      data: figure,
    ),
  );
}

/// Each name with its number and a bar, which is full for the largest.
class _Bars extends StatelessWidget {
  const _Bars(this.rows);
  final List<(String, int)> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const Text('0');
    final most = math.max(1, rows.map((row) => row.$2).reduce(math.max));
    return Column(
      spacing: 9,
      children: [
        for (final (label, count) in rows)
          HaqBar(label: label, value: '$count', part: count / most),
      ],
    );
  }
}

/// An article as a book, with how often people looked for it.
class _Searched extends StatelessWidget {
  const _Searched(this.number, this.title, this.searches);
  final String number;
  final String? title;
  final int searches;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final texts = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Row(
        spacing: 14,
        children: [
          ExcludeSemantics(child: HaqSpine.short(number)),
          Expanded(
            child: Text(
              title == null
                  ? articleChip(number, ur: ur)
                  : text.adminArticle(number, _own(title!, ur)),
            ),
          ),
          Text(
            '$searches',
            style: texts.titleMedium!.copyWith(
              color: HaqPalette.of(context).green,
            ),
          ),
        ],
      ),
    );
  }
}
