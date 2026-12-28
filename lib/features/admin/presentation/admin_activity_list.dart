import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/supabase_admin_activity_repository.dart';
import '../domain/admin_activity.dart';

/// Newest audit rows, shared by the admin screens. A signed-out session is an error.
final recentActivityProvider = FutureProvider.autoDispose<List<AuditEvent>>((
  ref,
) async {
  final admin = ref.watch(signedInUserProvider);
  if (admin == null) throw StateError('Session unavailable');
  return ref.read(adminActivityRepositoryProvider).recent(admin);
}, retry: (_, _) => null);

/// The audit actions the server writes, said as the design's activity log
/// says them ("Approved …"). The rows carry no names, so a label says only
/// what was done. An action not listed here keeps its raw name, with spaces.
String _actionLabel(String action, bool ur) => switch (action) {
  'lawyer_application_approve' =>
    ur ? 'وکیل کی ایک درخواست منظور کی' : 'Approved a lawyer application',
  'lawyer_application_reject' =>
    ur ? 'وکیل کی ایک درخواست مسترد کی' : 'Rejected a lawyer application',
  'lawyer_suspended' => ur ? 'ایک وکیل کو معطل کیا' : 'Suspended a lawyer',
  'lawyer_reinstated' => ur ? 'ایک وکیل کو بحال کیا' : 'Reinstated a lawyer',
  'report_dismissed' => ur ? 'ایک رپورٹ خارج کی' : 'Dismissed a report',
  'report_resolved_action_taken' =>
    ur ? 'ایک رپورٹ پر کارروائی کی' : 'Took action on a report',
  'citizen_suspended' => ur ? 'ایک شہری کو معطل کیا' : 'Suspended a citizen',
  'citizen_reinstated' => ur ? 'ایک شہری کو بحال کیا' : 'Reinstated a citizen',
  'citizen_suspended_again' =>
    ur
        ? 'ایک معطل شہری نے دوبارہ سائن اپ کیا اور اب بھی معطل ہے'
        : 'A suspended citizen signed up again and is still suspended',
  _ => action.replaceAll('_', ' '),
};

String _when(DateTime time, bool ur) {
  final date = DateFormat('d MMM yyyy, h:mm a').format(time.toLocal());
  return ur ? isolated(date) : date;
}

/// Read-only list of recent audit rows. Empty and error states are shown as
/// they are; no rows are invented.
class AdminActivityList extends ConsumerWidget {
  const AdminActivityList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final activity = ref.watch(recentActivityProvider);
    return activity.when(
      // After a failure the next try shows progress.
      skipLoadingOnRefresh: !activity.hasError,
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => HaqActionNotice(
        message: ur
            ? 'سرگرمی لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔'
            : 'Activity could not be loaded. Try again.',
        actionLabel: AppLocalizations.of(context).retry,
        onAction: () => ref.invalidate(recentActivityProvider),
      ),
      data: (events) {
        if (events.isEmpty) {
          return EntryCard(
            child: Text(ur ? 'ابھی کوئی سرگرمی نہیں۔' : 'No recent activity.'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final event in events)
              EntryCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _actionLabel(event.action, ur),
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      _when(event.occurredAt, ur),
                      style: theme.textTheme.bodySmall,
                    ),
                    if (event.reason != null && event.reason!.trim().isNotEmpty)
                      Text(isolatedLines(event.reason!)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
