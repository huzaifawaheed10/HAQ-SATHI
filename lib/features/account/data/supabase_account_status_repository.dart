import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  Future<AccountStatus> getMyAccountStatus() async => parseAccountStatus(
    await _client.rpc<dynamic>('get_my_account_status').maybeSingle(),
  );
}
