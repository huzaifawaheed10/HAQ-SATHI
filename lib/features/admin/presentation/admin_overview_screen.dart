import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/supabase_admin_activity_repository.dart';
import '../data/supabase_admin_review_repository.dart';
import '../domain/admin_activity.dart';

/// Pending licence applications from the existing verification repository.
final pendingLawyerCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final auth = ref.watch(authenticationControllerProvider);
  if (auth is! AuthenticationAuthenticated) return 0;
  final items = await ref
      .read(adminReviewRepositoryProvider)
      .pending(auth.identity.userId);
  return items.length;
}, retry: (_, _) => null);

/// Newest audit rows. A signed-out session is an error, not an empty list.
final recentActivityProvider = FutureProvider.autoDispose<List<AuditEvent>>((
  ref,
) async {
  final auth = ref.watch(authenticationControllerProvider);
  if (auth is! AuthenticationAuthenticated) {
    throw StateError('Session unavailable');
  }
  return ref.read(adminActivityRepositoryProvider).recent(auth.identity.userId);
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

  Future<void> _refresh() async {
    ref.invalidate(pendingLawyerCountProvider);
    ref.invalidate(recentActivityProvider);
    // Errors are already shown per card; refresh only waits for both reloads.
    await Future.wait([
      ref.read(pendingLawyerCountProvider.future).then((_) {}, onError: (_) {}),
      ref.read(recentActivityProvider.future).then((_) {}, onError: (_) {}),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final pending = ref.watch(pendingLawyerCountProvider);
    final title = ur ? 'ایڈمن کنسول' : 'Admin Console';

    return RefreshIndicator(
      onRefresh: _refresh,
      child: EntryPage(
        title: title,
        compactHeader: true,
        brandedAppBar: true,
        header: EntryScreenHeader.neutral(title: title, pill: null),
        children: [
          SegmentedButton<_AdminTab>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: _AdminTab.overview,
                label: _SegmentLabel(ur ? 'جائزہ' : 'Overview'),
              ),
              ButtonSegment(
                value: _AdminTab.licenses,
                label: _SegmentLabel(ur ? 'لائسنس' : 'Licenses'),
              ),
              ButtonSegment(
                value: _AdminTab.reports,
                label: _SegmentLabel(ur ? 'رپورٹس' : 'Reports'),
              ),
              ButtonSegment(
                value: _AdminTab.content,
                label: _SegmentLabel(ur ? 'مواد' : 'Content'),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (selection) =>
                setState(() => _tab = selection.first),
          ),
          const SizedBox(height: 16),
          switch (_tab) {
            _AdminTab.overview => _OverviewTab(ur: ur, pending: pending),
            _AdminTab.licenses => _LicensesTab(ur: ur, pending: pending),
            _AdminTab.reports => _ReportsTab(ur: ur),
            _AdminTab.content => _ContentTab(ur: ur),
          },
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.ur, required this.pending});
  final bool ur;
  final AsyncValue<int> pending;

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
                child: _KpiCard(
                  label: ur ? 'زیرِ جائزہ وکلا' : 'Lawyers pending',
                  value: pending,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NotConnectedKpi(
                  label: ur ? 'کھلی رپورٹس' : 'Open reports',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _NotConnectedKpi(label: ur ? 'تصدیق شدہ وکلا' : 'Verified lawyers'),
        const SizedBox(height: 12),
        _NotConnectedKpi(
          label: ur
              ? 'شہر کے لحاظ سے تصدیق شدہ وکلا'
              : 'Verified lawyers by city',
        ),
        const SizedBox(height: 12),
        _NotConnectedKpi(label: ur ? 'پوچھے گئے سوالات' : 'Questions asked'),
        const SizedBox(height: 12),
        _NotConnectedKpi(
          label: ur ? 'اس ہفتے کے سوالات' : 'Questions this week',
        ),
        const SizedBox(height: 12),
        _NotConnectedKpi(
          label: ur ? 'درخواستیں بذریعہ حیثیت' : 'Requests by status',
        ),
        const SizedBox(height: 12),
        _NotConnectedKpi(
          label: ur ? 'سب سے زیادہ تلاش شدہ آرٹیکل' : 'Most searched articles',
        ),
        const SizedBox(height: 16),
        Text(
          ur ? 'حالیہ سرگرمی' : 'Recent activity',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const _ActivityList(),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value});
  final String label;
  final AsyncValue<int> value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ur = isUrduContext(context);
    final Widget figure = value.when(
      loading: () => const SizedBox(
        height: 28,
        width: 28,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      error: (_, _) => Text(ur ? 'لوڈ نہیں ہو سکا' : 'Could not load'),
      data: (count) => Text(
        '$count',
        style: theme.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          color: theme.colorScheme.primary,
        ),
      ),
    );
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          figure,
        ],
      ),
    );
  }
}

/// A figure the design shows but no backend source exists for yet.
/// Keeps a segment label on one line. It shrinks to fit rather than breaking
/// a word across lines.
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, softWrap: false, maxLines: 1),
  );
}

class _NotConnectedKpi extends StatelessWidget {
  const _NotConnectedKpi({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => EntryCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        const HaqNotConnectedNote(),
      ],
    ),
  );
}

/// Read-only list of recent audit rows. Empty and error states are shown as
/// they are; no rows are invented.
class _ActivityList extends ConsumerWidget {
  const _ActivityList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final activity = ref.watch(recentActivityProvider);
    return activity.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => EntryCard(
        child: Text(
          ur
              ? 'سرگرمی لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔'
              : 'Activity could not be loaded. Try again.',
        ),
      ),
      data: (events) {
        if (events.isEmpty) {
          return EntryCard(
            child: Text(ur ? 'ابھی کوئی سرگرمی نہیں۔' : 'No recent activity.'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final event in events)
              EntryCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.action.replaceAll('_', ' '),
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      DateFormat('d MMM yyyy, h:mm a')
                          .format(event.occurredAt.toLocal()),
                      style: theme.textTheme.bodySmall,
                    ),
                    if (event.reason != null && event.reason!.trim().isNotEmpty)
                      Text(event.reason!),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LicensesTab extends StatelessWidget {
  const _LicensesTab({required this.ur, required this.pending});
  final bool ur;
  final AsyncValue<int> pending;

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
              pending.maybeWhen(
                data: (count) => ur
                    ? '$count درخواستیں زیرِ جائزہ'
                    : '$count applications pending',
                orElse: () =>
                    ur ? 'درخواستیں لوڈ ہو رہی ہیں' : 'Loading applications',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => context.go(adminReviewPath),
        child: Text(ur ? 'لائسنس جائزہ کھولیں' : 'Open licence review'),
      ),
    ],
  );
}

class _ReportsTab extends StatelessWidget {
  const _ReportsTab({required this.ur});
  final bool ur;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      EntryCard(
        child: Row(
          children: [
            Expanded(
              child: Text(
                ur
                    ? 'رپورٹس کی سروس ابھی منسلک نہیں۔'
                    : 'The reports service is not connected yet.',
              ),
            ),
            const HaqNotConnectedNote(),
          ],
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => context.go(adminReportsPath),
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
