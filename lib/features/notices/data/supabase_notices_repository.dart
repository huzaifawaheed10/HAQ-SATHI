import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/notice.dart';

final noticesRepositoryProvider = Provider<NoticesRepository>(
  (ref) => SupabaseNoticesRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseNoticesRepository implements NoticesRepository {
  SupabaseNoticesRepository(this.client);
  final SupabaseClient client;

  /// The list shows no older ones.
  static const _shown = 50;

  Session _session(String owner) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    return session;
  }

  @override
  Future<List<Notice>> load(String owner) async {
    final session = _session(owner);
    final rows = await client
        .from('notifications')
        .select('id,kind,created_at,read_at')
        .eq('recipient_id', owner)
        .order('created_at', ascending: false)
        .limit(_shown)
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    _session(owner);
    return [
      for (final row in rows)
        Notice(
          id: row['id'] as String,
          kind: NoticeKind.parse(row['kind']),
          at: DateTime.parse(row['created_at'] as String),
          isNew: row['read_at'] == null,
        ),
    ];
  }

  @override
  Future<void> markRead(String owner, List<String> ids) async {
    if (ids.isEmpty) return;
    final session = _session(owner);
    await client
        .from('notifications')
        // The server puts its own time in place of this word.
        .update({'read_at': 'now'})
        .eq('recipient_id', owner)
        .inFilter('id', ids)
        .isFilter('read_at', null)
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
  }
}
