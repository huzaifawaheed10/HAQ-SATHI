import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/contact_state.dart';

/// The signed-in person's accepted requests and cases whose other person is
/// gone, by the id of the request or case. The rest are not in it.
///
/// It is empty on a server that cannot say, and after a failure: the lists it
/// belongs to matter more.
Future<Map<String, ContactState>> loadGoneContacts(
  SupabaseClient client,
  Session session,
) async {
  try {
    final rows = await client
        .rpc<List<Map<String, dynamic>>>(
          'get_my_unavailable_contacts',
          params: const {},
          get: true,
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    return {
      for (final row in rows)
        (row['request_id'] ?? row['case_id']) as String: row['can_end'] == true
            ? ContactState.goneCanEnd
            : ContactState.gone,
    };
  } catch (_) {
    return const {};
  }
}
