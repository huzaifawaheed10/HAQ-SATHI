import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/consultation.dart';

final class SupabaseConsultationRepository implements ConsultationRepository {
  const SupabaseConsultationRepository(this._client);

  static const _pageSize = 50;

  final SupabaseClient _client;

  @override
  Future<List<Consultation>> mine() => guardRemote(() async {
    final result = <Consultation>[];
    Map<String, dynamic>? last;
    // Bounded paging: at most the latest 200 requests.
    for (var page = 0; page < 4; page++) {
      final rows = (await _client.rpc<List<dynamic>>(
        'get_my_consultation_requests',
        params: {
          'p_limit': _pageSize,
          if (last != null) ...{
            'p_before_created_at': last['created_at'],
            'p_before_request_id': last['request_id'],
          },
        },
      )).cast<Map<String, dynamic>>();
      result.addAll(rows.map(parseConsultation));
      if (rows.length < _pageSize) break;
      last = rows.last;
    }
    return result;
  });

  @override
  Future<void> submit(NewConsultation request) => guardRemote(
    () => _client.rpc<dynamic>(
      'submit_consultation_request',
      params: {
        'p_lawyer_id': request.lawyerId,
        'p_purpose': request.purpose.wire,
        'p_description': request.description,
        'p_citizen_shares_phone': request.sharePhone,
        'p_idempotency_key': request.idempotencyKey,
        'p_article_numbers': request.articleNumbers,
      },
    ),
  );

  @override
  Future<void> decide(
    String id, {
    required bool accept,
    required bool sharePhone,
  }) => guardRemote(
    () => _client.rpc<dynamic>(
      'decide_consultation_request',
      params: {
        'p_request_id': id,
        'p_decision': accept ? 'accepted' : 'declined',
        'p_lawyer_shares_phone': accept && sharePhone,
      },
    ),
  );

  @override
  Future<void> withdrawPhone(String id) => guardRemote(
    () => _client.rpc<dynamic>(
      'withdraw_my_phone_sharing',
      params: {'p_request_id': id},
    ),
  );

  @override
  Future<String?> counterpartPhone(String id) => guardRemote(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_accepted_contact',
      params: {'p_request_id': id},
    );
    return rows.isEmpty
        ? null
        : (rows.first as Map<String, dynamic>)['phone'] as String?;
  });
}

Consultation parseConsultation(Map<String, dynamic> row) => Consultation(
  id: row['request_id'] as String,
  iAmLawyer: row['my_side'] == 'lawyer',
  counterpartId: row['counterpart_id'] as String,
  counterpartName: row['counterpart_name'] as String? ?? '',
  purpose: ConsultationPurpose.values.firstWhere(
    (purpose) => purpose.wire == row['purpose'],
  ),
  description: row['description'] as String,
  articleNumbers: (row['article_numbers'] as List<dynamic>? ?? const [])
      .cast<String>(),
  status: ConsultationStatus.values.byName(row['status'] as String),
  myPhoneShared: row['my_phone_shared'] as bool,
  counterpartPhoneShared: row['counterpart_phone_shared'] as bool,
  createdAt: DateTime.parse(row['created_at'] as String),
);
