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
    if (_readyUser(auth) case final userId?) {
      // The same session changed, for example a registration choice was used
      // or expired. Recheck without taking the user off the screen in use.
      unawaited(_resolve(userId, ++_generation));
      return;
    }
    _reload(auth);
  }

  /// The user id when [auth] is the signed-in user whose account is already
  /// ready; otherwise null.
  String? _readyUser(AuthenticationState auth) {
    final current = state;
    if (auth is AuthenticationAuthenticated &&
        current is AccountReady &&
        current.userId == auth.identity.userId) {
      return current.userId;
    }
    return null;
  }

  /// Forgets the known account and resolves it again from the start.
  void _reload(AuthenticationState auth) {
    final generation = ++_generation;
    if (auth is AuthenticationAuthenticated) {
      state = const AccountLoading();
      unawaited(_resolve(auth.identity.userId, generation));
    } else {
      state = _forUnauthenticated(auth);
    }
  }

  Future<void> _resolve(String userId, int generation) async {
    AccountStatus? account;
    var unanswered = false;
    try {
      account = await ref
          .read(accountStatusRepositoryProvider)
          .getMyAccountStatus();
    } on AccountUnanswered {
      unanswered = true;
    } catch (_) {
      // An answer that gives no access.
    }
    if (!ref.mounted || generation != _generation) return;
    final current = state;
    // A ready account stays when the server gives no answer: a weak signal
    // must not close the screen in use and lose what was typed on it. The
    // server still checks every call.
    if (unanswered && current is AccountReady) return;
    if (account == null) {
      state = const AccountResolutionError();
    } else if (current is! AccountReady ||
        current.userId != userId ||
        current.account != account) {
      state = AccountReady(userId, account);
    }
  }

  /// Resolves the account again from the start. The router shows the start
  /// screen until it is ready.
  void retry() {
    final auth = ref.read(authenticationControllerProvider);
    if (auth is AuthenticationAuthenticated) {
      _reload(auth);
    } else if (auth is AuthenticationRecoverableFailure) {
      ref.read(authenticationControllerProvider.notifier).retryRestoration();
    }
  }

  /// Revalidate the known account without discarding the screen in use: on
  /// resume, after a foreground flow, or when a screen tries again. Tells
  /// the app only when something about the account changed, and is done once
  /// the server answered or gave no answer.
  Future<void> refreshCurrentAccount() async {
    final auth = ref.read(authenticationControllerProvider);
    if (_readyUser(auth) case final userId?) {
      await _resolve(userId, ++_generation);
    } else {
      retry();
    }
  }
}
