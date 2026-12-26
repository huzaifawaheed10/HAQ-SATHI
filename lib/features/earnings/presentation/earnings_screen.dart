import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/lawyer_navigation.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/app_theme.dart';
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
    final theme = Theme.of(context);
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
        final paid = data.entries.where((e) => e.paid).toList();
        final pending = data.entries.where((e) => e.pending).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _statRow(
              _StatTile(
                label: ur ? 'موصول رقم' : 'Money received',
                value: rupeesLabel(data.receivedPaisa),
              ),
              _StatTile(
                label: ur ? 'باقی رقم' : 'Still to receive',
                value: rupeesLabel(data.stillToReceivePaisa),
              ),
            ),
            const SizedBox(height: 12),
            _statRow(
              _StatTile(
                label: ur ? 'مکمل مقدمات' : 'Completed cases',
                value: ur
                    ? isolated('${data.completedCases} / ${data.totalCases}')
                    : '${data.completedCases} / ${data.totalCases}',
              ),
              _StatTile(
                label: ur ? 'مفت (پرو بونو)' : 'Free (Pro Bono)',
                value: ur
                    ? '${data.freeCases} مقدمات'
                    : '${data.freeCases} ${data.freeCases == 1 ? 'case' : 'cases'}',
              ),
            ),
            const SizedBox(height: 12),
            _StatTile(
              label: ur ? 'اوسط فیس' : 'Average fee',
              value: switch (data.averageFeePaisa) {
                final paisa? => rupeesLabel(paisa),
                null => ur ? 'ابھی کوئی فیس نہیں' : 'No fee yet',
              },
              note: ur
                  ? 'مفت مقدمات شامل نہیں۔'
                  : 'Free cases are not counted.',
            ),
            const SizedBox(height: 12),
            // One month has nothing to compare it with.
            if (_period == EarningsPeriod.allTime &&
                data.months.isNotEmpty) ...[
              _MonthsCard(months: data.months, ur: ur),
              const SizedBox(height: 12),
            ],
            _CasesByCard(
              title: ur ? 'قسم کے حساب سے مقدمات' : 'Cases by type',
              rows: [
                for (final (:type, :cases, :feePaisa) in data.caseTypes)
                  (name: _typeName(type, ur), cases: cases, feePaisa: feePaisa),
              ],
              ur: ur,
            ),
            const SizedBox(height: 12),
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
              ur: ur,
            ),
            const SizedBox(height: 12),
            _StatusBar(
              completed: data.completedCases,
              pending: data.pendingCases,
              free: data.freeCases,
              ur: ur,
            ),
            const SizedBox(height: 16),
            Text(
              ur ? 'باقی ادائیگیاں' : 'Pending',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (pending.isEmpty)
              EntryCard(
                child: Text(
                  ur ? 'کوئی باقی ادائیگی نہیں۔' : 'No pending payments.',
                ),
              ),
            for (final entry in pending) ...[
              _FeeRow(entry: entry, ur: ur, onMarkPaid: () => _markPaid(entry)),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            Text(ur ? 'ادا شدہ' : 'Paid', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (paid.isEmpty)
              EntryCard(
                child: Text(
                  ur
                      ? 'ابھی کوئی ادائیگی درج نہیں۔'
                      : 'No payments recorded yet.',
                ),
              ),
            for (final entry in paid) ...[
              _FeeRow(entry: entry, ur: ur),
              const SizedBox(height: 8),
            ],
            if (data.freeCases > 0) ...[
              const SizedBox(height: 8),
              Text(
                ur ? 'مفت مقدمات' : 'Free cases',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final entry in data.entries.where((e) => e.isFree)) ...[
                _FeeRow(entry: entry, ur: ur),
                const SizedBox(height: 8),
              ],
            ],
          ],
        );
      },
    );

    return EntryPage(
      title: ur ? 'آمدنی' : 'Earnings',
      compactHeader: true,
      brandedAppBar: true,
      showBackButton: false,
      header: EntryScreenHeader.neutral(
        title: ur ? 'آمدنی' : 'Earnings',
        pill: null,
      ),
      bottomNavigationBar: LawyerNavigation(selectedIndex: 2, ur: ur),
      children: [
        SegmentedButton<EarningsPeriod>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: EarningsPeriod.allTime,
              label: Text(ur ? 'کل وقت' : 'All time'),
            ),
            ButtonSegment(
              value: EarningsPeriod.thisMonth,
              label: Text(ur ? 'اس مہینے' : 'This month'),
            ),
          ],
          selected: {_period},
          onSelectionChanged: (selection) =>
              setState(() => _period = selection.first),
        ),
        const SizedBox(height: 16),
        body,
        const SizedBox(height: 16),
        Text(
          ur
              ? 'HaqSathi ادائیگیاں وصول نہیں کرتا۔ یہ صرف آپ کی درج شدہ فیس دکھاتا ہے۔'
              : 'HaqSathi does not process payments. It shows only the fees you enter.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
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
                          style: small,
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
  const _CasesByCard({
    required this.title,
    required this.rows,
    required this.ur,
  });
  final String title;

  /// The most cases first.
  final List<({String name, int cases, int feePaisa})> rows;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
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
                Text(name),
                Text(
                  ur
                      ? '$cases مقدمات · ${isolated(rupeesLabel(feePaisa))}'
                      : '$cases ${cases == 1 ? 'case' : 'cases'} · ${rupeesLabel(feePaisa)}',
                  style: TextStyle(color: p.mute),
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

/// Done / pending / free bar. Completed includes free cases, as in the tiles
/// above, so the two segments add up to the total cases.
class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.completed,
    required this.pending,
    required this.free,
    required this.ur,
  });
  final int completed;
  final int pending;
  final int free;
  final bool ur;

  @override
  Widget build(BuildContext context) {
    final palette = HaqPalette.of(context);
    final total = completed + pending;
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: palette.line)),
                  FractionallySizedBox(
                    widthFactor: total == 0 ? 0 : completed / total,
                    heightFactor: 1,
                    child: ColoredBox(color: palette.green),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              Text('${ur ? 'مکمل' : 'Completed'} $completed'),
              Text('${ur ? 'باقی' : 'Pending'} $pending'),
              Text('${ur ? 'مفت' : 'Free'} $free'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Two figures of the same height: digits next to Urdu letters are taller.
Widget _statRow(Widget first, Widget second) => IntrinsicHeight(
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: first),
      const SizedBox(width: 12),
      Expanded(child: second),
    ],
  ),
);

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.note});
  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.primary,
            ),
          ),
          if (note case final note?)
            Text(note, style: theme.textTheme.bodySmall),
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
