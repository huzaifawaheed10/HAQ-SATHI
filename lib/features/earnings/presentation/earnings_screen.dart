import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/presentation/session_providers.dart';
import '../data/supabase_earnings_repository.dart';
import '../domain/earnings.dart';

final earningsRepositoryProvider = Provider<EarningsRepository>(
  (ref) => SupabaseEarningsRepository(ref.watch(supabaseClientProvider)),
);

final earningsProvider = FutureProvider.autoDispose
    .family<Earnings, EarningsPeriod>((ref, period) {
      ref.watch(userIdProvider);
      return ref.watch(earningsRepositoryProvider).fetch(period);
    });

class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  EarningsPeriod _period = EarningsPeriod.all;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return HaqScaffold(
      title: l.earnings,
      onRefresh: () async => ref.invalidate(earningsProvider),
      subHeader: ChoiceChips(
        tabs: true,
        options: {
          EarningsPeriod.all: l.allTime,
          EarningsPeriod.month: l.thisMonth,
        },
        selected: {_period},
        onSelected: (value) => setState(() => _period = value),
      ),
      children: [
        AsyncView(
          value: ref.watch(earningsProvider(_period)),
          onRetry: () => ref.invalidate(earningsProvider),
          builder: _Dashboard.new,
        ),
        InfoNote(l.earningsNote),
      ],
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard(this.data);

  final Earnings data;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.haq;
    final maxType = data.byType.fold(1, (m, g) => math.max(m, g.cases));
    final maxCourt = data.byCourt.fold(1, (m, g) => math.max(m, g.cases));
    return Column(
      spacing: 12,
      children: [
        TileGrid(
          children: [
            StatTile(
              l.moneyReceived,
              context.rupees(data.receivedPaisa),
              color: c.accent,
            ),
            StatTile(l.stillToReceive, context.rupees(data.outstandingPaisa)),
            StatTile(l.total, context.rupees(data.totalPaisa)),
            StatTile(l.averageFee, context.rupees(data.averageFeePaisa)),
            StatTile(
              l.completedCases,
              '${data.completedCases} / ${data.totalCases}',
            ),
            StatTile(l.freeProBono, '${data.freeCases}', color: c.gold),
          ],
        ),
        HaqCard.column(
          title: l.moneyByMonth,
          children: [MonthChart(data.byMonth)],
        ),
        HaqCard.column(
          title: l.doneAndPending,
          children: [
            KeyValueRow(l.completed, '${data.completedCases}'),
            ProgressLine(
              data.totalCases == 0 ? 0 : data.completedCases / data.totalCases,
            ),
            KeyValueRow(l.pending, '${data.pendingCases}'),
          ],
        ),
        if (data.byType.isNotEmpty)
          HaqCard.column(
            title: l.casesByType,
            children: [
              for (final group in data.byType) ...[
                KeyValueRow(
                  group.name,
                  '${l.caseCount(group.cases)} · '
                  '${context.rupees(group.feesPaisa ?? 0)}',
                ),
                ProgressLine(group.cases / maxType),
              ],
            ],
          ),
        if (data.byCourt.isNotEmpty)
          HaqCard.column(
            title: l.casesByCourt,
            children: [
              for (final group in data.byCourt) ...[
                KeyValueRow(group.name, l.caseCount(group.cases)),
                ProgressLine(group.cases / maxCourt),
              ],
            ],
          ),
      ],
    );
  }
}

/// Paired bars for the last six months, on one shared rupee scale.
class MonthChart extends StatelessWidget {
  const MonthChart(this.months, {super.key});

  final List<MonthTotals> months;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.haq;
    final shown = months.length > 6
        ? months.sublist(months.length - 6)
        : months;
    final highest = shown.fold(
      0,
      (top, m) => math.max(top, math.max(m.receivedPaisa, m.outstandingPaisa)),
    );
    if (highest == 0) {
      return Text(l.noMoneyYet, style: context.text.bodySmall);
    }
    Widget key(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        Container(width: 10, height: 10, color: color),
        Text(label, style: context.text.bodySmall),
      ],
    );
    Widget bar(int paisa, Color color) => Expanded(
      child: FractionallySizedBox(
        alignment: Alignment.bottomCenter,
        heightFactor: paisa / highest,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Wrap(
          spacing: 14,
          children: [
            key(c.accent, l.paid),
            key(HaqColors.light.gold, l.due),
            Text(
              l.chartTop(context.rupees(highest)),
              style: context.text.bodySmall,
            ),
          ],
        ),
        // Time runs left to right in both languages.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            spacing: 10,
            children: [
              for (final month in shown)
                Expanded(
                  child: Semantics(
                    label: l.monthSummary(
                      DateFormat.yMMM(l.localeName).format(month.month),
                      context.rupees(month.receivedPaisa),
                      context.rupees(month.outstandingPaisa),
                    ),
                    excludeSemantics: true,
                    child: Column(
                      spacing: 4,
                      children: [
                        Container(
                          height: 110,
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: c.line)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            spacing: 2,
                            children: [
                              bar(month.receivedPaisa, c.accent),
                              bar(month.outstandingPaisa, HaqColors.light.gold),
                            ],
                          ),
                        ),
                        FittedBox(
                          child: Text(
                            DateFormat.MMM(l.localeName).format(month.month),
                            style: context.text.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
