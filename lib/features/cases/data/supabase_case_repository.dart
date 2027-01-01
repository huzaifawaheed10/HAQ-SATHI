import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/legal_case.dart';

final class SupabaseCaseRepository implements CaseRepository {
  const SupabaseCaseRepository(this._client);

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> _rows(String function) => guardRemote(
    () async =>
        (await _client.rpc<List<dynamic>>(function))
            .cast<Map<String, dynamic>>(),
  );

  Future<void> _call(String function, Map<String, Object?> params) =>
      guardRemote(() => _client.rpc<dynamic>(function, params: params));

  @override
  Future<List<LegalCase>> mine() async => [
    for (final row in await _rows('get_my_case_list')) parseCase(row),
  ];

  @override
  Future<List<SharedCase>> sharedWithMe() async => [
    for (final row in await _rows('get_my_shared_cases'))
      SharedCase(
        id: row['case_id'] as String,
        lawyerName: row['lawyer_name'] as String? ?? '',
        title: row['title'] as String,
        court: row['court'] as String,
        stage: CaseStage.values.byName(row['stage'] as String),
        sharedAt: DateTime.parse(row['shared_at'] as String),
        hearingAt: _time(row['hearing_at']),
        withdrawnAt: _time(row['withdrawn_at']),
        latestUpdate: row['latest_update'] as String?,
      ),
  ];

  @override
  Future<List<CaseUpdate>> updates(String caseId) => guardRemote(() async {
    final rows = await _client
        .from('case_updates')
        .select('body, visible_to_client, posted_at')
        .eq('case_id', caseId)
        .order('posted_at', ascending: false)
        .limit(200);
    return [
      for (final row in rows)
        CaseUpdate(
          body: row['body'] as String,
          visibleToClient: row['visible_to_client'] as bool,
          postedAt: DateTime.parse(row['posted_at'] as String),
        ),
    ];
  });

  static Map<String, Object?> _details(CaseDraft draft) => {
    'p_title': draft.title,
    'p_client_name': draft.clientName,
    'p_court': draft.court,
    'p_case_type': draft.caseType,
    'p_hearing_at': draft.hearingAt?.toUtc().toIso8601String(),
    'p_reminder_minutes': draft.reminderMinutes,
    'p_private_notes': draft.privateNotes,
    'p_fee_amount_paisa': draft.feePaisa,
  };

  @override
  Future<void> create(
    CaseDraft draft, {
    required bool free,
    required bool share,
    String? requestId,
  }) => _call('create_case', {
    ..._details(draft),
    'p_accepted_request_id': requestId,
    'p_payment_status': free ? 'free' : 'unpaid',
    'p_share_with_client': share,
  });

  @override
  Future<void> update(String caseId, CaseDraft draft) =>
      _call('update_case', {..._details(draft), 'p_case_id': caseId});

  @override
  Future<void> advance(String caseId, CaseStage next) => _call(
    'advance_case_stage',
    {'p_case_id': caseId, 'p_next_stage': next.name},
  );

  @override
  Future<void> postUpdate(
    String caseId,
    String body, {
    required bool visible,
  }) => _call('post_case_update', {
    'p_case_id': caseId,
    'p_body': body,
    'p_visible_to_client': visible,
  });

  @override
  Future<void> markPaid(String caseId) =>
      _call('mark_case_paid', {'p_case_id': caseId});

  @override
  Future<void> withdrawSharing(String caseId) =>
      _call('withdraw_case_sharing', {'p_case_id': caseId});

  @override
  Future<List<ActiveSharing>> activeSharing() async => [
    for (final row in await _rows('get_my_active_sharing'))
      ActiveSharing(
        kind: row['sharing_kind'] == 'phone'
            ? SharingKind.phone
            : SharingKind.legalCase,
        relatedId: row['related_id'] as String,
        name: row['counterpart_name'] as String? ?? '',
        since: DateTime.parse(row['started_at'] as String),
      ),
  ];
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value) : null;

LegalCase parseCase(Map<String, dynamic> row) => LegalCase(
  id: row['case_id'] as String,
  title: row['title'] as String,
  court: row['court'] as String,
  caseType: row['case_type'] as String,
  stage: CaseStage.values.byName(row['stage'] as String),
  clientName: row['client_name'] as String,
  feePaisa: row['fee_amount_paisa'] as int,
  payment: PaymentStatus.values.byName(row['payment_status'] as String),
  createdAt: DateTime.parse(row['created_at'] as String),
  hearingAt: _time(row['hearing_at']),
  privateNotes: row['private_notes'] as String?,
  reminderMinutes: row['reminder_minutes'] as int?,
  sharedWithName: row['shared_with_name'] as String?,
  sharedAt: _time(row['shared_at']),
  shareWithdrawnAt: _time(row['share_withdrawn_at']),
);
