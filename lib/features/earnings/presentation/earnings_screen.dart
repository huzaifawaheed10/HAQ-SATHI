import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/lawyer_navigation.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/earnings_repository.dart';
import '../domain/earnings.dart';

final earningsSummaryProvider = FutureProvider.autoDispose
    .family<EarningsSummary, EarningsPeriod>((ref, period) async {
      final auth = ref.watch(authenticationControllerProvider);
      if (auth is! AuthenticationAuthenticated) {
        throw const EarningsNotConnected();
      }
      return ref
          .read(earningsRepositoryProvider)
          .summary(auth.identity.userId, period);
    }, retry: (_, _) => null);

String _pkr(int amount) => 'Rs. ${NumberFormat('#,##0', 'en').format(amount)}';

/// S05 Earnings (lawyer). Figures come only from fees the lawyer enters.
class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  EarningsPeriod _period = EarningsPeriod.allTime;

  Future<void> _markPaid(FeeEntry entry) async {
    final ur = isUrduContext(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(ur ? 'ادائیگی درج کریں؟' : 'Mark this fee as paid?'),
        content: Text(
          ur
              ? '${_pkr(entry.amount)} وصول ہونے کے طور پر درج ہوگا۔'
              : '${_pkr(entry.amount)} will be recorded as received.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(ur ? 'منسوخ' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(ur ? 'ادائیگی درج کریں' : 'Mark Paid'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final auth = ref.read(authenticationControllerProvider);
    if (auth is! AuthenticationAuthenticated) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(earningsRepositoryProvider)
          .markPaid(auth.identity.userId, entry);
      ref.invalidate(earningsSummaryProvider);
    } on EarningsNotConnected {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ur
                ? 'یہ کارروائی ابھی منسلک نہیں ہے۔'
                : 'This action is not connected yet.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ur
                ? 'ادائیگی درج نہیں ہو سکی۔ دوبارہ کوشش کریں۔'
                : 'Payment could not be recorded. Try again.',
          ),
        ),
      );
    }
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
      error: (error, _) {
        if (error is EarningsNotConnected) {
          return HaqEmptyState(
            icon: Icons.bar_chart,
            title: ur
                ? 'آمدنی ابھی منسلک نہیں'
                : 'Earnings are not connected yet',
            body: ur
                ? 'فیس درج کرنے کی سروس منسلک ہونے کے بعد یہاں رقم دکھائی دے گی۔'
                : 'Money you record for cases will appear here once the earnings service is connected.',
          );
        }
        return HaqEmptyState(
          icon: Icons.error_outline,
          title: ur ? 'آمدنی لوڈ نہیں ہو سکی' : 'Earnings could not be loaded',
          body: ur ? 'دوبارہ کوشش کریں۔' : 'Try again.',
          actionLabel: ur ? 'دوبارہ کوشش کریں' : 'Try again',
          onAction: () => ref.invalidate(earningsSummaryProvider(_period)),
        );
      },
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
        final pending = data.entries
            .where((e) => !e.paid && !e.isFree)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: ur ? 'موصول رقم' : 'Money received',
                    value: _pkr(data.received),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    label: ur ? 'باقی رقم' : 'Still to receive',
                    value: _pkr(data.stillToReceive),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: ur ? 'مکمل مقدمات' : 'Completed cases',
                    value: '${data.completedCases} / ${data.totalCases}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatTile(
                    label: ur ? 'مفت (پرو بونو)' : 'Free (Pro Bono)',
                    value: ur
                        ? '${data.freeCases} مقدمات'
                        : '${data.freeCases} ${data.freeCases == 1 ? 'case' : 'cases'}',
                  ),
                ),
              ],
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

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final String value;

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
                Text(entry.clientLabel, style: theme.textTheme.titleSmall),
                if (!entry.isFree) Text(_pkr(entry.amount)),
              ],
            ),
          ),
          if (entry.isFree)
            Text(ur ? 'مفت' : 'Free')
          else if (onMarkPaid != null)
            FilledButton(
              onPressed: onMarkPaid,
              child: Text(ur ? 'ادائیگی درج کریں' : 'Mark Paid'),
            )
          else
            Text(ur ? 'ادا شدہ' : 'Paid'),
        ],
      ),
    );
  }
}
