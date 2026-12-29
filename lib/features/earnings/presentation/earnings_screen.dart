import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/lawyer_navigation.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../../cases/domain/case_fee.dart';
import '../../cases/domain/lawyer_case_draft.dart' show CaseType;
import '../../cases/presentation/case_actions.dart';
import '../data/earnings_repository.dart';
import '../domain/earnings.dart';

final earningsSummaryProvider = FutureProvider.autoDispose
    .family<EarningsSummary, EarningsPeriod>((ref, period) async {
      final lawyer = ref.watch(signedInUserProvider);
      if (lawyer == null) throw StateError('Session unavailable');
      return ref.read(earningsRepositoryProvider).summary(lawyer, period);
    }, retry: (_, _) => null);

/// S05 Earnings (lawyer). Figures come only from fees the lawyer enters.
class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  EarningsPeriod _period = EarningsPeriod.allTime;

  void _markPaid(FeeEntry entry) {
    final auth = ref.read(authenticationControllerProvider);
    if (auth is! AuthenticationAuthenticated) return;
    showMarkPaidDialog(
      context,
      ref,
      lawyerId: auth.identity.userId,
      caseId: entry.caseId,
      title: entry.title,
      feePaisa: entry.amountPaisa,
      onChanged: () {
        if (mounted) ref.invalidate(earningsSummaryProvider);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final text = AppLocalizations.of(context);
    final palette = HaqPalette.of(context);
    final summary = ref.watch(earningsSummaryProvider(_period));

    final Widget body = summary.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(
            ur ? 'آمدنی لوڈ ہو رہی ہے…' : 'Loading earnings…',
            textAlign: TextAlign.center,
          ),
        ],
      ),
      error: (_, _) => HaqEmptyState(
        icon: Icons.error_outline,
        title: ur ? 'آمدنی لوڈ نہیں ہو سکی' : 'Earnings could not be loaded',
        body: ur ? 'دوبارہ کوشش کریں۔' : 'Try again.',
        actionLabel: ur ? 'دوبارہ کوشش کریں' : 'Try again',
        onAction: () => ref.invalidate(earningsSummaryProvider(_period)),
      ),
      data: (data) {
        if (data.entries.isEmpty) {
          return HaqEmptyState(
            icon: Icons.receipt_long_outlined,
            title: ur ? 'ابھی کوئی فیس نہیں' : 'No fees yet',
            body: ur
                ? 'مقدمات میں فیس درج کریں تو رقم یہاں دکھائی دے گی۔'
                : 'Fees you add to cases appear here.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            HaqRow([
              HaqMetric(
                labelFirst: true,
                larger: 1,
                label: ur ? 'موصول رقم' : 'Money received',
                value: rupeesLabel(data.receivedPaisa),
                color: palette.green,
              ),
              HaqMetric(
                labelFirst: true,
                larger: 1,
                label: ur ? 'باقی رقم' : 'Still to receive',
                value: rupeesLabel(data.stillToReceivePaisa),
              ),
            ]),
            HaqRow([
              HaqMetric(
                labelFirst: true,
                larger: 1,
                label: ur ? 'مکمل مقدمات' : 'Completed cases',
                value: ur
                    ? isolated('${data.completedCases} / ${data.totalCases}')
                    : '${data.completedCases} / ${data.totalCases}',
              ),
              HaqMetric(
                labelFirst: true,
                larger: 1,
                label: ur ? 'مفت (پرو بونو)' : 'Free (Pro Bono)',
                value: text.casesCount(data.freeCases),
                color: palette.goldInk,
              ),
            ]),
            // One month has nothing to compare it with.
            if (_period == EarningsPeriod.allTime && data.months.isNotEmpty)
              _MonthsCard(months: data.months, ur: ur),
            _CasesByCard(
              title: text.earningsByArea,
              rows: [
                for (final (:type, :cases, :feePaisa) in data.caseTypes)
                  (name: _typeName(type, ur), cases: cases, feePaisa: feePaisa),
              ],
            ),
            _DoneAndPending(
              completed: data.completedCases,
              pending: data.pendingCases,
            ),
            EntryCard(
              title: text.freeCases,
              child: HaqFact(text.earningsTaken, '${data.freeCases}'),
            ),
          ],
        );
      },
    );

    final data = summary.value;
    return EntryPage(
      title: ur ? 'آمدنی' : 'Earnings',
      gap: 10,
      chip: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          for (final (period, label) in [
            (EarningsPeriod.allTime, ur ? 'کل وقت' : 'All time'),
            (EarningsPeriod.thisMonth, text.earningsMonth),
          ])
            HaqChoice(
              label: label,
              selected: _period == period,
              quiet: true,
              onSelected: (_) => setState(() => _period = period),
            ),
        ],
      ),
      action: data == null || data.entries.isEmpty
          ? null
          : HaqMenu([
              HaqMenuItem(
                Icons.receipt_long_outlined,
                text.earningsPayments,
                () => _showPayments(data),
              ),
              HaqMenuItem(
                Icons.bar_chart_rounded,
                text.earningsMore,
                () => _showMore(data),
              ),
            ]),
      bottomNavigationBar: LawyerNavigation(selectedIndex: 2, ur: ur),
      children: [body],
    );
  }

  /// Every fee, with what is still to be paid first.
  void _showPayments(EarningsSummary data) {
    final ur = isUrduContext(context);
    final text = AppLocalizations.of(context);
    final titles = Theme.of(context).textTheme.titleSmall;
    final paid = data.entries.where((e) => e.paid);
    final pending = data.entries.where((e) => e.pending);
    final free = data.entries.where((e) => e.isFree);
    showHaqSheet(context, text.earningsPayments, [
      Text(text.earningsPending, style: titles),
      if (pending.isEmpty)
        Text(ur ? 'کوئی باقی ادائیگی نہیں۔' : 'No pending payments.'),
      for (final entry in pending)
        _FeeRow(
          entry: entry,
          ur: ur,
          onMarkPaid: () {
            Navigator.pop(context);
            _markPaid(entry);
          },
        ),
      Text(ur ? 'ادا شدہ' : 'Paid', style: titles),
      if (paid.isEmpty)
        Text(ur ? 'ابھی کوئی ادائیگی درج نہیں۔' : 'No payments recorded yet.'),
      for (final entry in paid) _FeeRow(entry: entry, ur: ur),
      if (free.isNotEmpty) Text(text.freeCases, style: titles),
      for (final entry in free) _FeeRow(entry: entry, ur: ur),
      HaqNote(text.earningsNote),
    ]);
  }

  void _showMore(EarningsSummary data) {
    final ur = isUrduContext(context);
    final average = data.averageFeePaisa;
    showHaqSheet(context, AppLocalizations.of(context).earningsMore, [
      HaqMetric(
        labelFirst: true,
        label: ur
            ? 'اوسط فیس، مفت مقدمات کے بغیر'
            : 'Average fee, without free cases',
        value: average == null
            ? (ur ? 'ابھی کوئی فیس نہیں' : 'No fee yet')
            : rupeesLabel(average),
      ),
      _CasesByCard(
        title: ur ? 'عدالت کے حساب سے مقدمات' : 'Cases by court',
        rows: [
          for (final (:name, :cases, :feePaisa) in data.courts)
            (
              name: name.isEmpty
                  ? (ur ? 'کوئی عدالت درج نہیں' : 'No court saved')
                  : isolated(name),
              cases: cases,
              feePaisa: feePaisa,
            ),
        ],
      ),
    ]);
  }
}

TextStyle? _chartTitle(BuildContext context) =>
    Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontWeight: FontWeight.w700);

/// The design's "Money by month": what was paid and what is due, as two bars
/// for each month.
class _MonthsCard extends StatelessWidget {
  const _MonthsCard({required this.months, required this.ur});
  final List<MonthMoney> months;
  final bool ur;

  static const _barHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final locale = Localizations.localeOf(context).toString();
    final paid = ur ? 'ادا شدہ' : 'Paid';
    final due = ur ? 'باقی' : 'Due';
    final most = months.fold(
      1,
      (most, m) => math.max(most, math.max(m.paidPaisa, m.duePaisa)),
    );
    final small = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: p.mute);
    Widget legend(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: small),
      ],
    );
    Widget bar(Color color, int paisa) => Container(
      width: 14,
      height: _barHeight * paisa / most,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(
                ur ? 'مہینے کے حساب سے رقم' : 'Money by month',
                style: _chartTitle(context),
              ),
              ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    legend(p.green, paid),
                    const SizedBox(width: 8),
                    legend(AppTheme.antiqueGold, due),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final month in months)
                Expanded(
                  child: Semantics(
                    container: true,
                    label:
                        '${DateFormat.yMMMM(locale).format(month.month)}: '
                        '$paid ${rupeesLabel(month.paidPaisa)}, '
                        '$due ${rupeesLabel(month.duePaisa)}',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        SizedBox(
                          height: _barHeight,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              bar(p.green, month.paidPaisa),
                              const SizedBox(width: 2),
                              bar(AppTheme.antiqueGold, month.duePaisa),
                            ],
                          ),
                        ),
                        Container(height: 1, color: p.line),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat.MMM(locale).format(month.month),
                          style: small?.copyWith(color: p.ink),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String _typeName(String type, bool ur) =>
    switch (CaseType.values.asNameMap()[type]) {
      final known? => caseTypeLabel(known, ur),
      null when type.isEmpty => ur ? 'دیگر' : 'Other',
      null => isolated(type),
    };

/// The design's "Cases by practice area", used for the type of a case and for
/// its court. The bar is full for the row with the most cases.
class _CasesByCard extends StatelessWidget {
  const _CasesByCard({required this.title, required this.rows});
  final String title;

  /// The most cases first.
  final List<({String name, int cases, int feePaisa})> rows;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final text = AppLocalizations.of(context);
    final small = Theme.of(context).textTheme.bodySmall!;
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: _chartTitle(context)),
          for (final (:name, :cases, :feePaisa) in rows) ...[
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text(name, style: small),
                Text(
                  '${text.casesCount(cases)} · ${isolated(rupeesLabel(feePaisa))}',
                  style: small.copyWith(color: p.mute),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // The line above says the same.
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: cases / rows.first.cases,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
                color: p.green,
                backgroundColor: p.mint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Completed includes free cases, as in the tiles above, so the two add up to
/// the total.
class _DoneAndPending extends StatelessWidget {
  const _DoneAndPending({required this.completed, required this.pending});
  final int completed;
  final int pending;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final text = AppLocalizations.of(context);
    final total = completed + pending;
    return EntryCard(
      title: text.earningsDonePending,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          HaqFact(text.earningsCompleted, text.casesCount(completed)),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : completed / total,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              color: p.green,
              backgroundColor: p.line,
            ),
          ),
          HaqFact(text.earningsPending, text.casesCount(pending)),
        ],
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({required this.entry, required this.ur, this.onMarkPaid});
  final FeeEntry entry;
  final bool ur;
  final VoidCallback? onMarkPaid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return EntryCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isolated(entry.clientName),
                  style: theme.textTheme.titleSmall,
                ),
                Text(isolated(entry.title)),
                if (!entry.isFree) Text(rupeesLabel(entry.amountPaisa)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (onMarkPaid != null)
            FilledButton(onPressed: onMarkPaid, child: Text(markPaidLabel(ur)))
          else
            Text(feeStatusLabel(entry.status, ur)),
        ],
      ),
    );
  }
}
