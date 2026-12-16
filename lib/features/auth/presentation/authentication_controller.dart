import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/supabase_authentication_repository.dart';
import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';
import 'authentication_state.dart';

final authenticationControllerProvider =
    NotifierProvider<AuthenticationController, AuthenticationState>(
      AuthenticationController.new,
    );

/// Manages SDK session state only; authorization remains server-authoritative.
final class AuthenticationController extends Notifier<AuthenticationState> {
  int _revision = 0;
  AuthenticationOperation? _operation;
  Timer? _expiryTimer;

  @override
  AuthenticationState build() {
    final repository = ref.watch(authenticationRepositoryProvider);
    final revision = ++_revision;
    _operation = null;
    _expiryTimer?.cancel();
    final subscription = repository.changes.listen(
      _onEvent,
      onError: (Object error, StackTrace stackTrace) {
        if (!ref.mounted) return;
        _revision++;
        _operation = null;
        _expiryTimer?.cancel();
        _setFailure(safeAuthenticationFailure(error));
      },
    );
    ref.onDispose(() {
      _revision++;
      _expiryTimer?.cancel();
      unawaited(subscription.cancel());
    });
    unawaited(_restore(repository, revision));
    return const AuthenticationInitializing();
  }

  bool _current(int revision) => ref.mounted && _revision == revision;

  Future<void> _restore(
    AuthenticationRepository repository,
    int revision,
  ) async {
    try {
      final identity = await repository.restoreSession();
      if (!_current(revision)) return;
      if (identity == null) {
        state = const AuthenticationUnauthenticated();
      } else {
        _setAuthenticated(identity);
      }
    } catch (error) {
      if (_current(revision)) _setFailure(safeAuthenticationFailure(error));
    }
  }

  void retryRestoration() {
    if (_operation != null || state is AuthenticationAwaitingProvider) return;
    _expiryTimer?.cancel();
    state = const AuthenticationInitializing();
    unawaited(
      _restore(ref.read(authenticationRepositoryProvider), ++_revision),
    );
  }

  void _onEvent(AuthenticationEvent event) {
    if (!ref.mounted) return;
    // A sign-in event racing an explicit sign-out cannot restore the UI state.
    if (_operation == AuthenticationOperation.signOut &&
        event.kind == AuthenticationEventKind.authenticated) {
      return;
    }
    _revision++;
    _operation = null;
    _expiryTimer?.cancel();
    switch (event.kind) {
      case AuthenticationEventKind.authenticated:
        final identity = event.identity;
        if (identity == null) {
          _setFailure(
            const AuthenticationFailure(AuthenticationFailureKind.unexpected),
          );
        } else {
          _setAuthenticated(identity);
        }
      case AuthenticationEventKind.signedOut:
        state = const AuthenticationUnauthenticated();
      case AuthenticationEventKind.sessionExpired:
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.sessionExpired),
        );
    }
  }

  void _setAuthenticated(AuthenticationIdentity identity) {
    _expiryTimer?.cancel();
    final expiresAt = identity.expiresAt;
    if (expiresAt != null) {
      final remaining = expiresAt.difference(DateTime.now().toUtc());
      if (remaining <= Duration.zero) {
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.sessionExpired),
        );
        return;
      }
      final revision = _revision;
      _expiryTimer = Timer(remaining, () {
        if (!_current(revision)) return;
        _revision++;
        _operation = null;
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.sessionExpired),
        );
      });
    }
    state = AuthenticationAuthenticated(identity);
  }

  void _setFailure(AuthenticationFailure failure) {
    state = AuthenticationRecoverableFailure(failure.kind);
  }

  Future<void> signIn(AuthenticationProvider provider) async {
    if (_operation != null ||
        state is AuthenticationInitializing ||
        state is AuthenticationAuthenticated ||
        state is AuthenticationAwaitingProvider) {
      return;
    }
    _expiryTimer?.cancel();
    _operation = AuthenticationOperation.signIn;
    final revision = ++_revision;
    state = const AuthenticationInProgress(AuthenticationOperation.signIn);
    try {
      await ref.read(authenticationRepositoryProvider).startSignIn(provider);
      if (_current(revision)) state = AuthenticationAwaitingProvider(provider);
    } catch (error) {
      if (_current(revision)) _setFailure(safeAuthenticationFailure(error));
    } finally {
      if (_current(revision)) _operation = null;
    }
  }

  /// Clears the UI's waiting state; it cannot cancel an already-open browser.
  void dismissProviderWait() {
    if (state is! AuthenticationAwaitingProvider) return;
    _revision++;
    state = const AuthenticationUnauthenticated();
  }

  Future<void> signOut() async {
    if (_operation == AuthenticationOperation.signOut) return;
    _expiryTimer?.cancel();
    _operation = AuthenticationOperation.signOut;
    final revision = ++_revision;
    state = const AuthenticationInProgress(AuthenticationOperation.signOut);
    try {
      await ref.read(authenticationRepositoryProvider).signOut();
      if (_current(revision)) state = const AuthenticationUnauthenticated();
    } catch (error) {
      if (_current(revision)) _setFailure(safeAuthenticationFailure(error));
    } finally {
      if (_current(revision)) _operation = null;
    }
  }
}
