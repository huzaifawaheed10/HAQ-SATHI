import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../rights/data/bundled_rights_content_repository.dart';
import '../data/supabase_admin_overview_repository.dart';
import '../data/supabase_admin_review_repository.dart';
import '../domain/admin_overview.dart';
import 'admin_page.dart';

/// The licence applications that wait for a decision.
final pendingLawyerCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final admin = ref.watch(signedInUserProvider);
  if (admin == null) throw StateError('Session unavailable');
  final items = await ref.read(adminReviewRepositoryProvider).pending(admin);
  return items.length;
}, retry: (_, _) => null);

final overviewCountsProvider = FutureProvider.autoDispose<AdminOverviewCounts>((
  ref,
) async {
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
    final p = HaqPalette.of(context);
    final pending = ref.watch(pendingLawyerCountProvider);
    final counts = ref.watch(overviewCountsProvider);
    final searched = ref.watch(searchedArticlesProvider);
    Widget tile(String label, AsyncValue<int> value, Color color) => HaqMetric(
      labelFirst: true,
      larger: 3,
      label: label,
      value: switch (value) {
        AsyncData(:final value) => '$value',
        AsyncError() => '–',
        _ => '…',
      },
      color: color,
    );
    AsyncValue<int> count(int Function(AdminOverviewCounts counts) of) =>
        counts.whenData(of);

    return AdminPage(
      tab: AdminTab.overview,
      onRefresh: () => _refresh(ref),
      children: [
        if (_failed(pending) || _failed(counts) || _failed(searched))
          HaqActionNotice(
            message: ur
                ? 'کچھ اعداد لوڈ نہیں ہو سکے۔ کنکشن دیکھیں اور دوبارہ کوشش کریں۔'
                : 'Some figures could not be loaded. Check your connection and try again.',
            actionLabel: text.retry,
            onAction: () => _refresh(ref),
          ),
        HaqRow([
          tile(
            ur ? 'تصدیق شدہ وکلا' : 'Verified lawyers',
            count((counts) => counts.verifiedLawyers),
            p.green,
          ),
          tile(text.adminPendingReview, pending, p.goldInk),
        ]),
        HaqRow([
          tile(
            ur ? 'کھلی رپورٹس' : 'Open reports',
            count((counts) => counts.openReports),
            p.redInk,
          ),
          tile(
            text.adminQuestions,
            count((counts) => counts.questionsAsked),
            p.ink,
          ),
        ]),
        _FigureCard(
          title: ur
              ? 'شہر کے لحاظ سے تصدیق شدہ وکلا'
              : 'Verified lawyers by city',
          plain: true,
          value: counts,
          figure: (counts) => _Bars(
            [
              for (final (:city, :lawyers) in counts.lawyersByCity)
                (
                  city != null
                      ? cityLabel(city, urdu: ur)
                      : (ur ? 'شہر منتخب نہیں' : 'No city set'),
                  lawyers,
                ),
            ],
            track: p.mint,
            color: p.ink,
            number: TextStyle(color: p.mute, fontWeight: FontWeight.w400),
          ),
        ),
        _FigureCard(
          title: text.adminSearched,
          plain: true,
          value: searched,
          figure: (articles) => articles.isEmpty
              ? Text(text.adminSearchedNone)
              : Column(
                  spacing: 6,
                  children: [
                    for (final (:number, :title, :searches) in articles)
                      HaqFact(
                        title == null
                            ? articleChip(number, ur: ur)
                            : text.adminArticle(number, _own(title, ur)),
                        '$searches',
                        color: p.ink,
                        number: TextStyle(
                          color: p.green,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
        ),
        _FigureCard(
          title: ur ? 'درخواستیں بذریعہ حیثیت' : 'Requests by status',
          value: counts,
          figure: (counts) => _Bars([
            for (final MapEntry(key: status, value: requests)
                in counts.requestsByStatus.entries)
              (_statusLabel(status, ur), requests),
          ], track: p.line),
        ),
        _FigureCard(
          title: text.adminQuestions,
          value: counts,
          figure: (counts) => Column(
            spacing: 6,
            children: [
              HaqFact(text.adminQuestionsTotal, '${counts.questionsAsked}'),
              HaqFact(text.adminQuestionsWeek, '${counts.questionsThisWeek}'),
            ],
          ),
        ),
      ],
    );
  }
}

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
class _FigureCard<T> extends StatelessWidget {
  const _FigureCard({
    required this.title,
    this.plain = false,
    required this.value,
    required this.figure,
  });
  final String title;

  /// See [EntryCard.plain].
  final bool plain;
  final AsyncValue<T> value;
  final Widget Function(T value) figure;

  @override
  Widget build(BuildContext context) => EntryCard(
    title: title,
    plain: plain,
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
  const _Bars(this.rows, {required this.track, this.color, this.number});
  final List<(String, int)> rows;

  /// Behind the bars.
  final Color track;

  /// See [HaqFact].
  final Color? color;
  final TextStyle? number;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const Text('0');
    final p = HaqPalette.of(context);
    final most = math.max(1, rows.map((row) => row.$2).reduce(math.max));
    return Column(
      spacing: 8,
      children: [
        for (final (label, count) in rows)
          Column(
            spacing: 4,
            children: [
              HaqFact(label, '$count', color: color, number: number),
              // The number above says the same.
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: count / most,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  color: p.green,
                  backgroundColor: track,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
