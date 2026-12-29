import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/lawyer_case_draft.dart';

final lawyerCaseRepositoryProvider = Provider<LawyerCaseRepository>(
  (ref) => SupabaseLawyerCaseRepository(ref.watch(supabaseClientProvider)),
);

/// New cases through the create_case function.
final class SupabaseLawyerCaseRepository implements LawyerCaseRepository {
  const SupabaseLawyerCaseRepository(this.client);
  final SupabaseClient client;

  static const _timeout = Duration(seconds: 15);

  /// The signed-in session of [owner], or null when there is none.
  Session? _session(String owner) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      return null;
    }
    return session;
  }

  static Map<String, Object?> _params(NewCaseDraft draft) => {
    'p_accepted_request_id': draft.requestId,
    'p_title': draft.title,
    'p_client_name': draft.clientName,
    'p_court': draft.court,
    'p_case_type': draft.caseType.name,
    'p_hearing_at': draft.hearingAt.toUtc().toIso8601String(),
    'p_reminder_minutes': draft.reminderMinutes,
    'p_private_notes': draft.notes.isEmpty ? null : draft.notes,
    'p_fee_amount_paisa': draft.feePaisa,
    'p_payment_status': draft.payment.atFirst.name,
    'p_share_with_client': draft.share,
  };

  @override
  Future<String> create(String lawyerId, NewCaseDraft draft) async {
    final session = _session(lawyerId);
    // Not sent, so nothing can have been saved.
    if (session == null) throw const CaseSaveFailure(CaseSaveProblem.notSaved);
    final Object? caseId;
    try {
      caseId = await client
          .rpc<dynamic>('create_case', params: _params(draft))
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: _timeout);
    } on PostgrestException catch (error) {
      if (error.code == 'PT403') {
        throw const CaseSaveFailure(CaseSaveProblem.blocked);
      }
      throw CaseSaveFailure(
        serverRefused(error)
            ? CaseSaveProblem.notSaved
            : CaseSaveProblem.unconfirmed,
      );
    } catch (_) {
      throw const CaseSaveFailure(CaseSaveProblem.unconfirmed);
    }
    // The function answers with the new case's id.
    if (caseId is! String ||
        caseId.isEmpty ||
        client.auth.currentSession?.user.id != lawyerId) {
      throw const CaseSaveFailure(CaseSaveProblem.unconfirmed);
    }
    return caseId;
  }

  @override
  Future<String?> findSaved(String lawyerId, NewCaseDraft draft) async {
    final session = _session(lawyerId);
    if (session == null) {
      throw const CaseSaveFailure(CaseSaveProblem.unconfirmed);
    }
    try {
      final rows = await client
          .rpc<List<Map<String, dynamic>>>(
            'get_my_cases',
            params: const {},
            get: true,
          )
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: _timeout);
      if (client.auth.currentSession?.user.id != lawyerId) {
        throw StateError('Session changed');
      }
      for (final row in rows) {
        if (_matches(row, draft)) return row['case_id'] as String;
      }
      return null;
    } catch (_) {
      throw const CaseSaveFailure(CaseSaveProblem.unconfirmed);
    }
  }

  /// Every detail the form sent, as get_my_cases returns it.
  static bool _matches(Map<String, dynamic> row, NewCaseDraft draft) {
    final hearing = row['hearing_at'];
    final hearingAt = hearing is String ? DateTime.tryParse(hearing) : null;
    return row['title'] == draft.title &&
        row['client_name'] == draft.clientName &&
        row['court'] == draft.court &&
        row['case_type'] == draft.caseType.name &&
        hearingAt != null &&
        hearingAt.isAtSameMomentAs(draft.hearingAt) &&
        row['reminder_minutes'] == draft.reminderMinutes &&
        row['fee_amount_paisa'] == draft.feePaisa &&
        row['payment_status'] == draft.payment.atFirst.name &&
        row['private_notes'] == (draft.notes.isEmpty ? null : draft.notes);
  }
}
