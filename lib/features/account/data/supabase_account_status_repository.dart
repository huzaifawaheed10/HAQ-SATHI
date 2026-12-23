import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/account_status.dart';

final accountStatusRepositoryProvider = Provider<AccountStatusRepository>(
  (ref) => SupabaseAccountStatusRepository(ref.watch(supabaseClientProvider)),
);

/// Empty, malformed and unknown responses are errors, never implied access.
AccountStatus parseAccountStatus(Map<String, dynamic>? row) {
  if (row == null) throw const FormatException('Missing account status');
  if (!row.containsKey('lawyer_status')) {
    throw const FormatException('Missing lawyer status');
  }
  final role = switch (row['account_role_text']) {
    'citizen' => AccountRole.citizen,
    'lawyer' => AccountRole.lawyer,
    'admin' => AccountRole.admin,
    _ => throw const FormatException('Unknown account role'),
  };
  final lawyerStatus = switch (row['lawyer_status']) {
    null => null,
    'pending' => LawyerApplicationStatus.pending,
    'verified' => LawyerApplicationStatus.verified,
    'rejected' => LawyerApplicationStatus.rejected,
    'suspended' => LawyerApplicationStatus.suspended,
    _ => throw const FormatException('Unknown lawyer status'),
  };
  final active = row['is_active'];
  final version = row['required_consent_version'];
  final consent = row['has_current_consent'];
  if (active is! bool ||
      consent is! bool ||
      version is! String ||
      version.trim().isEmpty) {
    throw const FormatException('Invalid account status');
  }
  return AccountStatus(
    role: role,
    isActive: active,
    lawyerStatus: lawyerStatus,
    requiredConsentVersion: version,
    hasCurrentConsent: consent,
  );
}

final class SupabaseAccountStatusRepository implements AccountStatusRepository {
  const SupabaseAccountStatusRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<AccountStatus> getMyAccountStatus() async {
    final dynamic rows;
    try {
      // Not maybeSingle(): with it the SDK replaces the error code of the
      // server by the HTTP status, and a refusal looks like a fault.
      rows = await _client
          .rpc<dynamic>('get_my_account_status')
          .retry(enabled: false, requestTimeout: requestLimit);
    } on PostgrestException catch (error) {
      if (serverRefused(error)) rethrow;
      throw const AccountUnanswered();
    } on Exception {
      // No connection, no answer in time, or a session that could not be
      // renewed. A session the server ended arrives as its own event.
      throw const AccountUnanswered();
    }
    return parseAccountStatus(switch (rows) {
      [final Map<String, dynamic> row] => row,
      _ => null,
    });
  }
}
