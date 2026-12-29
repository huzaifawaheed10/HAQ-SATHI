import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/own_files.dart';
import '../../../core/supabase/supabase_client_provider.dart';

final accountDeletionRepositoryProvider = Provider<AccountDeletionRepository>(
  (ref) => SupabaseAccountDeletionRepository(ref.watch(supabaseClientProvider)),
);

enum AccountDeletionFailure {
  /// The only administrator stays.
  lastAdmin,

  /// The server has no way to delete yet.
  notAvailable,

  /// A voice note or the photo of the bar card could not be deleted. The
  /// account stays with it.
  filesLeft,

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
      // The database cannot delete files, so it asks for that first. It lists
      // a hundred at a time.
      while (!await _delete(session.accessToken)) {
        if (!await _deleteFiles(owner)) {
          throw const AccountDeletionError(AccountDeletionFailure.filesLeft);
        }
      }
    } on AccountDeletionError {
      rethrow;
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

  /// False when the files of the account have to go first.
  Future<bool> _delete(String token) async {
    try {
      await client
          .rpc<dynamic>('delete_my_account')
          .setHeader('Authorization', 'Bearer $token')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 30));
      return true;
    } on PostgrestException catch (error) {
      if (error.code == 'PT409') return false;
      rethrow;
    }
  }

  /// False when none was deleted.
  Future<bool> _deleteFiles(String owner) async {
    var deleted = false;
    for (final name in ['voice-notes', 'bar-cards']) {
      final bucket = client.storage.from(name);
      try {
        final files = await ownFiles(bucket, owner);
        if (files.isEmpty) continue;
        final gone = await bucket.remove(files).timeout(requestLimit);
        deleted = deleted || gone.isNotEmpty;
      } catch (_) {
        // The server says whether one is left.
      }
    }
    return deleted;
  }
}
