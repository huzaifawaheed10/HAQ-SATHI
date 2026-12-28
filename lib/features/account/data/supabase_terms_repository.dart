import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/terms_repository.dart';

final termsRepositoryProvider = Provider<TermsRepository>(
  (ref) => SupabaseTermsRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseTermsRepository implements TermsRepository {
  const SupabaseTermsRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<void> accept(String version) async {
    final result = await _client
        .rpc<dynamic>(
          'record_terms_acceptance',
          params: {'p_terms_version': version},
        )
        .retry(enabled: false, requestTimeout: requestLimit);
    if (result is! String || DateTime.tryParse(result) == null) {
      throw const FormatException('Invalid terms receipt');
    }
  }
}
