import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/consent_repository.dart';

final consentRepositoryProvider = Provider<ConsentRepository>(
  (ref) => SupabaseConsentRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseConsentRepository implements ConsentRepository {
  const SupabaseConsentRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<void> accept(String version) async {
    final result = await _client
        .rpc<dynamic>(
          'record_consent_acceptance',
          params: {'p_consent_version': version},
        )
        .retry(enabled: false, requestTimeout: requestLimit);
    if (result is! String || DateTime.tryParse(result) == null) {
      throw const FormatException('Invalid consent receipt');
    }
  }
}
