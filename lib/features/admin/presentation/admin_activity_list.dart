import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/day_label.dart';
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
  'helpline_added' => ur ? 'ایک ہیلپ لائن شامل کی' : 'Added a helpline',
  'helpline_changed' => ur ? 'ایک ہیلپ لائن تبدیل کی' : 'Changed a helpline',
  'helpline_removed' => ur ? 'ایک ہیلپ لائن ہٹائی' : 'Removed a helpline',
  'article_review_recorded' =>
    ur ? 'ایک آرٹیکل کا جائزہ درج کیا' : 'Recorded the review of an article',
  'article_review_removed' =>
    ur ? 'ایک آرٹیکل کا جائزہ ہٹایا' : 'Removed the review of an article',
  _ => action.replaceAll('_', ' '),
};

/// The log as a card of short lines, the newest first. Empty and error states
/// are shown as they are; no rows are invented.
class AdminActivityLog extends ConsumerWidget {
  const AdminActivityLog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final activity = ref.watch(recentActivityProvider);
    String line(AuditEvent event) {
      final (:day, :hour) = dayAndHour(event.occurredAt, text);
      final reason = event.reason?.trim() ?? '';
      return '${_actionLabel(event.action, ur)}'
          '${reason.isEmpty ? '' : ': ${isolated(reason)}'} ($day $hour)';
    }

    return activity.when(
      // After a failure the next try shows progress.
      skipLoadingOnRefresh: !activity.hasError,
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => HaqActionNotice(
        message: ur
            ? 'سرگرمی لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔'
            : 'Activity could not be loaded. Try again.',
        actionLabel: text.retry,
        onAction: () => ref.invalidate(recentActivityProvider),
      ),
      data: (events) => EntryCard(
        title: text.adminActivityLog,
        plain: true,
        child: events.isEmpty
            ? Text(ur ? 'ابھی کوئی سرگرمی نہیں۔' : 'No recent activity.')
            : HaqBullets([
                for (final event in events) line(event),
              ], quiet: true),
      ),
    );
  }
}
