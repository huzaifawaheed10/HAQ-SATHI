import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';

final accountDeletionRepositoryProvider = Provider<AccountDeletionRepository>(
  (ref) => SupabaseAccountDeletionRepository(ref.watch(supabaseClientProvider)),
);

enum AccountDeletionFailure {
  /// The only administrator stays.
  lastAdmin,

  /// The server has no way to delete yet.
  notAvailable,

  /// Whether it happened is not known.
  unconfirmed,
}

final class AccountDeletionError implements Exception {
  const AccountDeletionError(this.failure);
  final AccountDeletionFailure failure;
}

abstract interface class AccountDeletionRepository {
  /// Deletes the account of [owner], who must be the person signed in.
  Future<void> delete(String owner);
}

final class SupabaseAccountDeletionRepository
    implements AccountDeletionRepository {
  const SupabaseAccountDeletionRepository(this.client);
  final SupabaseClient client;

  @override
  Future<void> delete(String owner) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw const AccountDeletionError(AccountDeletionFailure.unconfirmed);
    }
    try {
      await client
          .rpc<dynamic>('delete_my_account')
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 30));
    } on PostgrestException catch (error) {
      throw AccountDeletionError(switch (error.code) {
        '55000' => AccountDeletionFailure.lastAdmin,
        'PGRST202' || '42883' => AccountDeletionFailure.notAvailable,
        _ => AccountDeletionFailure.unconfirmed,
      });
    } catch (_) {
      throw const AccountDeletionError(AccountDeletionFailure.unconfirmed);
    }
  }
}
