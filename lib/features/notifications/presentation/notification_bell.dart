import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/presentation/session_providers.dart';
import '../data/supabase_notification_repository.dart';
import '../domain/app_notification.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => SupabaseNotificationRepository(ref.watch(supabaseClientProvider)),
);

final notificationsProvider = FutureProvider<List<AppNotification>>((
  ref,
) async {
  if (ref.watch(userIdProvider) == null) return const [];
  return ref.watch(notificationRepositoryProvider).latest();
});

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread =
        ref
            .watch(notificationsProvider)
            .value
            ?.where((item) => !item.isRead)
            .length ??
        0;
    return IconButton(
      tooltip: context.l10n.notificationsUnread(unread),
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        textColor: Colors.white,
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        backgroundColor: HaqColors.urgent,
        child: const Icon(LucideIcons.bell),
      ),
    );
  }
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final items = ref.watch(notificationsProvider);
    final unread = items.value?.any((item) => !item.isRead) ?? false;
    return HaqScaffold(
      title: l.notifications,
      onRefresh: () async => ref.invalidate(notificationsProvider),
      children: [
        if (unread)
          ActionButton(
            l.markAllRead,
            tone: ActionTone.soft,
            onPressed: () async {
              await ref
                  .read(notificationRepositoryProvider)
                  .markAllRead(ref.read(userIdProvider)!);
              ref.invalidate(notificationsProvider);
            },
          ),
        AsyncView(
          value: items,
          onRetry: () => ref.invalidate(notificationsProvider),
          builder: (list) => list.isEmpty
              ? MessageState(icon: LucideIcons.bell, title: l.noNotifications)
              : Column(
                  spacing: 10,
                  children: [for (final item in list) _NotificationCard(item)],
                ),
        ),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard(this.item);

  final AppNotification item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (text, route) = switch (item.kind) {
      NotificationKind.lawyerApplicationDecided => (l.notifyApplication, '/'),
      NotificationKind.consultationReceived => (
        l.notifyReceived,
        '/lawyer/requests',
      ),
      NotificationKind.consultationDecided => (l.notifyDecided, '/history'),
      NotificationKind.consultationCancelled => (l.notifyCancelled, '/history'),
      NotificationKind.caseShared => (l.notifyCaseShared, null),
      NotificationKind.caseSharingWithdrawn => (l.notifyWithdrawn, null),
      NotificationKind.caseStageChanged => (l.notifyStage, null),
      NotificationKind.caseUpdateShared => (l.notifyUpdate, null),
    };
    return HaqCard(
      color: item.isRead ? null : context.haq.mint,
      onTap: () => route == null
          ? context.push('/shared-case/${item.relatedId}')
          : context.go(route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: context.text.labelLarge),
          Text(context.dateTime(item.createdAt), style: context.text.bodySmall),
        ],
      ),
    );
  }
}
