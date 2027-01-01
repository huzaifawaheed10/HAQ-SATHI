import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/app_notification.dart';

final class SupabaseNotificationRepository implements NotificationRepository {
  const SupabaseNotificationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<AppNotification>> latest() => guardRemote(() async {
    final rows = await _client
        .from('notifications')
        .select('id, kind, related_id, created_at, read_at')
        .order('created_at', ascending: false)
        .limit(50);
    return [
      for (final row in rows)
        // A kind added by a newer server version is skipped, not fatal.
        if (NotificationKind.values
                .where((kind) => kind.wire == row['kind'])
                .firstOrNull
            case final kind?)
          AppNotification(
            id: row['id'] as String,
            kind: kind,
            relatedId: row['related_id'] as String?,
            createdAt: DateTime.parse(row['created_at'] as String),
            isRead: row['read_at'] != null,
          ),
    ];
  });

  @override
  Future<void> markAllRead(String userId) => guardRemote(
    () => _client
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('recipient_id', userId)
        .isFilter('read_at', null),
  );
}
