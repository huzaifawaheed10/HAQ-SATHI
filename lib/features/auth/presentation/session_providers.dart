import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/platform/reminder_service.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/session.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(
    ref.watch(supabaseClientProvider),
    config: ref.watch(appConfigProvider),
  ),
);

final authUserProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authRepositoryProvider).userChanges,
);

/// Null when signed out. Every private provider watches [userIdProvider], so
/// one account's data is discarded as soon as the account changes.
final sessionProvider = FutureProvider<Session?>((ref) async {
  final user = await ref.watch(authUserProvider.future);
  if (user == null) return null;
  try {
    final status = await ref.watch(authRepositoryProvider).fetchStatus();
    return Session(user: user, status: status);
  } catch (error) {
    return Session(user: user, error: error);
  }
});

final userIdProvider = Provider<String?>(
  (ref) => ref.watch(authUserProvider).value?.id,
);

final signInMethodsProvider = FutureProvider.autoDispose<SignInMethods>(
  (ref) => ref.watch(authRepositoryProvider).signInMethods(),
);

final sessionActionsProvider = Provider<SessionActions>(SessionActions.new);

class SessionActions {
  const SessionActions(this._ref);

  final Ref _ref;

  Future<void> signOut() async {
    await _clearDevice();
    await _ref.read(authRepositoryProvider).signOut();
  }

  Future<void> deleteAccount() async {
    await _ref.read(authRepositoryProvider).deleteAccount();
    await _clearDevice();
  }

  Future<void> _clearDevice() async {
    await _ref.read(reminderServiceProvider).cancelAll();
    await _ref.read(settingsProvider.notifier).clearPersonal();
  }
}
