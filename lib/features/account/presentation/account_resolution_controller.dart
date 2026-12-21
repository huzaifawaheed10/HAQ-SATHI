import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/supabase_account_status_repository.dart';
import '../domain/account_status.dart';

sealed class AccountResolutionState {
  const AccountResolutionState();
}

final class AccountLoading extends AccountResolutionState {
  const AccountLoading();
}

final class AccountSignedOut extends AccountResolutionState {
  const AccountSignedOut();
}

final class AccountReady extends AccountResolutionState {
  const AccountReady(this.userId, this.account);
  final String userId;
  final AccountStatus account;
}

final class AccountResolutionError extends AccountResolutionState {
  const AccountResolutionError();
}

final accountResolutionProvider =
    NotifierProvider<AccountResolutionController, AccountResolutionState>(
      AccountResolutionController.new,
    );

final class AccountResolutionController
    extends Notifier<AccountResolutionState> {
  int _generation = 0;

  @override
  AccountResolutionState build() {
    ref.listen(authenticationControllerProvider, (_, next) => _onAuth(next));
    ref.onDispose(() => _generation++);
    final auth = ref.read(authenticationControllerProvider);
    if (auth is AuthenticationAuthenticated) {
      unawaited(_resolve(auth.identity.userId, ++_generation));
      return const AccountLoading();
    }
    return _forUnauthenticated(auth);
  }

  AccountResolutionState _forUnauthenticated(AuthenticationState auth) {
    if (auth is AuthenticationInitializing) return const AccountLoading();
    if (auth is AuthenticationRecoverableFailure) {
      return const AccountResolutionError();
    }
    return const AccountSignedOut();
  }

  void _onAuth(AuthenticationState auth) {
    final generation = ++_generation;
    if (auth is AuthenticationAuthenticated) {
      state = const AccountLoading();
      unawaited(_resolve(auth.identity.userId, generation));
    } else {
      state = _forUnauthenticated(auth);
    }
  }

  Future<void> _resolve(String userId, int generation) async {
    try {
      final result = await ref
          .read(accountStatusRepositoryProvider)
          .getMyAccountStatus();
      if (ref.mounted && generation == _generation) {
        state = AccountReady(userId, result);
      }
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = const AccountResolutionError();
      }
    }
  }

  void retry() {
    final auth = ref.read(authenticationControllerProvider);
    if (auth is AuthenticationAuthenticated) {
      _onAuth(auth);
    } else if (auth is AuthenticationRecoverableFailure) {
      ref.read(authenticationControllerProvider.notifier).retryRestoration();
    }
  }

  /// Revalidate after an in-progress foreground flow without discarding its UI.
  void refreshCurrentAccount() {
    final auth = ref.read(authenticationControllerProvider);
    if (auth is AuthenticationAuthenticated && state is AccountReady) {
      unawaited(_resolve(auth.identity.userId, ++_generation));
    } else {
      retry();
    }
  }
}
