import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final lawyerWorkRepositoryProvider = Provider<LawyerWorkRepository>(
  (ref) => LawyerWorkRepository(ref.watch(supabaseClientProvider)),
);

class LawyerWorkItem {
  const LawyerWorkItem({required this.id, required this.title, required this.status, this.hasShare = false});
  final String id;
  final String title;
  final String status;
  final bool hasShare;
}

class LawyerWorkRepository {
  LawyerWorkRepository(this.client);
  final SupabaseClient client;

  Future<void> decide(String owner, String requestId, bool accept) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    await client.rpc<dynamic>(
      'decide_consultation_request',
      params: {
        'p_request_id': requestId,
        'p_decision': accept ? 'accepted' : 'declined',
        'p_lawyer_shares_phone': false,
      },
    ).setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != owner) throw StateError('Session changed');
  }

  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    final PostgrestTransformBuilder<List<Map<String, dynamic>>> query;
    if (cases) {
      query = client.rpc<List<Map<String, dynamic>>>('get_my_cases', params: const {}, get: true);
    } else {
      query = client.from('consultation_requests')
          .select('id,purpose,description,status')
          .eq('lawyer_id', owner)
          .order('created_at', ascending: false);
    }
    final rows = await query
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != owner) throw StateError('Session changed');
    final result = <LawyerWorkItem>[];
    for (final row in rows) {
      final id = (cases ? row['case_id'] : row['id']) as String;
      var hasShare = false;
      if (cases) {
        final share = await client.from('case_shares').select('case_id')
            .eq('lawyer_user_id', owner).eq('case_id', id).maybeSingle()
            .setHeader('Authorization', 'Bearer ${session.accessToken}')
            .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
        if (client.auth.currentSession?.user.id != owner) throw StateError('Session changed');
        hasShare = share != null;
      }
      result.add(LawyerWorkItem(id: id, title: (cases ? row['title'] : row['description']) as String,
          status: (cases ? row['stage'] : row['status']) as String, hasShare: hasShare));
    }
    return result;
  }
}
