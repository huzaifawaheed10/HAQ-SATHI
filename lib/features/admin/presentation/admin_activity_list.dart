import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/supabase_admin_activity_repository.dart';
import '../domain/admin_activity.dart';

/// Newest audit rows, shared by the admin screens. A signed-out session is an error.
final recentActivityProvider = FutureProvider.autoDispose<List<AuditEvent>>((
  ref,
) async {
  final auth = ref.watch(authenticationControllerProvider);
  if (auth is! AuthenticationAuthenticated) {
    throw StateError('Session unavailable');
  }
  return ref.read(adminActivityRepositoryProvider).recent(auth.identity.userId);
}, retry: (_, _) => null);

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
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => EntryCard(
        child: Text(
          ur
              ? 'Ã˜Â³Ã˜Â±ÃšÂ¯Ã˜Â±Ã™â€¦Ã›Å’ Ã™â€žÃ™Ë†ÃšË† Ã™â€ Ã›ÂÃ›Å’ÃšÂº Ã›ÂÃ™Ë† Ã˜Â³ÃšÂ©Ã›Å’Ã›â€ Ã˜Â¯Ã™Ë†Ã˜Â¨Ã˜Â§Ã˜Â±Ã›Â ÃšÂ©Ã™Ë†Ã˜Â´Ã˜Â´ ÃšÂ©Ã˜Â±Ã›Å’ÃšÂºÃ›â€'
              : 'Activity could not be loaded. Try again.',
        ),
      ),
      data: (events) {
        if (events.isEmpty) {
          return EntryCard(
            child: Text(
              ur
                  ? 'Ã˜Â§Ã˜Â¨ÃšÂ¾Ã›Å’ ÃšÂ©Ã™Ë†Ã˜Â¦Ã›Å’ Ã˜Â³Ã˜Â±ÃšÂ¯Ã˜Â±Ã™â€¦Ã›Å’ Ã™â€ Ã›ÂÃ›Å’ÃšÂºÃ›â€'
                  : 'No recent activity.',
            ),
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
