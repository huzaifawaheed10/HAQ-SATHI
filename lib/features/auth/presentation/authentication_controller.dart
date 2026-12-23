import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/supabase_authentication_repository.dart';
import '../data/oauth_attempt_store.dart';
import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';
import '../domain/oauth_attempt.dart';
import 'authentication_state.dart';

final authenticationControllerProvider =
    NotifierProvider<AuthenticationController, AuthenticationState>(
      AuthenticationController.new,
    );

/// Injectable clock keeps expiry behavior testable without changing device time.
final oauthClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Manages SDK session state only; authorization remains server-authoritative.
final class AuthenticationController extends Notifier<AuthenticationState> {
  int _revision = 0;
  AuthenticationOperation? _operation;
  Timer? _expiryTimer;
  Timer? _attemptTimer;
  OAuthAttempt? _attempt;
  late Future<void> _attemptReady;
  Future<void> _storageWrites = Future.value();
  bool _canBindAttempt = false;

  @override
  AuthenticationState build() {
    final repository = ref.watch(authenticationRepositoryProvider);
    final revision = ++_revision;
    _attemptReady = _loadAttempt();
    _operation = null;
    _expiryTimer?.cancel();
    final subscription = repository.changes.listen(
      _onEvent,
      onError: (Object error, StackTrace stackTrace) {
        if (!ref.mounted) return;
        // The SDK reports a renewal that found no internet here, and what a
        // sign-in link says, which any app or web page can open. Neither ends
        // a session; one that the server ended comes as an event.
        if (state is AuthenticationAuthenticated) return;
        final revision = ++_revision;
        _operation = null;
        _expiryTimer?.cancel();
        unawaited(_handleStreamFailure(error, revision));
      },
    );
    ref.onDispose(() {
      _revision++;
      _expiryTimer?.cancel();
      _attemptTimer?.cancel();
      unawaited(subscription.cancel());
    });
    unawaited(_restore(repository, revision));
    return const AuthenticationInitializing();
  }

  bool _current(int revision) => ref.mounted && _revision == revision;
  DateTime _now() => ref.read(oauthClockProvider)().toUtc();

  Future<void> _handleStreamFailure(Object error, int revision) async {
    try {
      await _attemptReady;
      if (!_current(revision)) return;
      if (_attempt != null && _attempt!.userId == null) {
        await _saveAttempt(_attempt!.abandon());
      }
      if (_current(revision)) _setFailure(safeAuthenticationFailure(error));
    } catch (_) {
      if (_current(revision)) {
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.unexpected),
        );
      }
    }
  }

  Future<void> _loadAttempt() async {
    final store = ref.read(oauthAttemptStoreProvider);
    _attempt = await store.read();
    if (_attempt != null &&
        !_attempt!.abandoned &&
        !_attempt!.validAt(_now())) {
      _attempt = _attempt!.userId == null ? _attempt!.abandon() : null;
      if (_attempt == null) {
        await store.clear();
      } else {
        await store.write(_attempt!);
      }
    }
    _scheduleAttemptExpiry();
  }

  Future<void> _saveAttempt(OAuthAttempt? value) {
    _attempt = value;
    final store = ref.read(oauthAttemptStoreProvider);
    final write = _storageWrites.then(
      (_) => value == null ? store.clear() : store.write(value),
    );
    // Later writes must still run after an earlier storage error.
    _storageWrites = write.catchError((Object _) {});
    _scheduleAttemptExpiry();
    return write;
  }

  void _scheduleAttemptExpiry() {
    _attemptTimer?.cancel();
    final attempt = _attempt;
    if (attempt == null || attempt.abandoned || !ref.mounted) return;
    final remaining = attempt.startedAt
        .add(const Duration(minutes: 30))
        .difference(_now());
    _attemptTimer = Timer(remaining.isNegative ? Duration.zero : remaining, () {
      if (!ref.mounted || !identical(_attempt, attempt)) return;
      unawaited(_expireAttempt(attempt));
    });
  }

  Future<void> _expireAttempt(OAuthAttempt attempt) async {
    try {
      if (!identical(_attempt, attempt)) return;
      await _saveAttempt(attempt.userId == null ? attempt.abandon() : null);
      if (!ref.mounted) return;
      final current = state;
      if (current is AuthenticationProviderAbandoned ||
          current is AuthenticationAwaitingProvider) {
        _setSignedOutState();
      } else if (current is AuthenticationAuthenticated) {
        state = AuthenticationAuthenticated(current.identity);
      }
    } catch (_) {
      if (ref.mounted) {
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.unexpected),
        );
      }
    }
  }

  Future<void> _restore(
    AuthenticationRepository repository,
    int revision,
  ) async {
    try {
      await _attemptReady;
      final identity = await repository.restoreSession();
      if (!_current(revision)) return;
      if (identity == null) {
        if (_attempt?.userId != null) await _saveAttempt(null);
        if (!_current(revision)) return;
        _canBindAttempt = true;
        _setSignedOutState();
      } else {
        await _acceptIdentity(identity, revision, restored: true);
      }
    } catch (error) {
      if (_current(revision)) _setFailure(safeAuthenticationFailure(error));
    }
  }

  void retryRestoration() {
    if (_operation != null ||
        state is AuthenticationAwaitingProvider ||
        state is AuthenticationProviderAbandoned) {
      return;
    }
    _expiryTimer?.cancel();
    state = const AuthenticationInitializing();
    _attemptReady = _loadAttempt();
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
    final revision = _revision;
    _operation = null;
    _expiryTimer?.cancel();
    // A token refresh for the user already signed in keeps that state while
    // it is handled. Passing through initializing made the account load again
    // and the router send the user to the start screen, then home, from any
    // screen (seen on Profile & Settings). Every other event starts afresh.
    if (!_refreshesCurrentUser(event)) {
      state = const AuthenticationInitializing();
    }
    unawaited(_handleEvent(event, revision));
  }

  bool _refreshesCurrentUser(AuthenticationEvent event) {
    final current = state;
    return event.kind == AuthenticationEventKind.authenticated &&
        !event.isSignIn &&
        current is AuthenticationAuthenticated &&
        current.identity.userId == event.identity?.userId;
  }

  Future<void> _handleEvent(AuthenticationEvent event, int revision) async {
    try {
      await _attemptReady;
      if (!_current(revision)) return;
      switch (event.kind) {
        case AuthenticationEventKind.authenticated:
          final identity = event.identity;
          if (identity == null) {
            _setFailure(
              const AuthenticationFailure(AuthenticationFailureKind.unexpected),
            );
          } else {
            await _acceptIdentity(
              identity,
              revision,
              restored: !event.isSignIn,
            );
          }
        case AuthenticationEventKind.signedOut:
          _canBindAttempt = true;
          if (_attempt?.userId != null) await _saveAttempt(null);
          if (_current(revision)) _setSignedOutState();
        case AuthenticationEventKind.sessionExpired:
          if (_attempt?.userId != null) await _saveAttempt(null);
          if (!_current(revision)) return;
          _setFailure(
            const AuthenticationFailure(
              AuthenticationFailureKind.sessionExpired,
            ),
          );
      }
    } catch (_) {
      if (_current(revision)) {
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.unexpected),
        );
      }
    }
  }

  void _setSignedOutState() {
    final attempt = _attempt;
    if (attempt == null || (attempt.abandoned && attempt.released)) {
      state = const AuthenticationUnauthenticated();
    } else if (attempt.abandoned) {
      state = const AuthenticationProviderAbandoned();
    } else if (!attempt.validAt(_now())) {
      state = const AuthenticationProviderAbandoned();
    } else {
      state = AuthenticationAwaitingProvider(
        AuthenticationProvider.values.byName(attempt.provider),
      );
    }
  }

  Future<void> _acceptIdentity(
    AuthenticationIdentity identity,
    int revision, {
    bool restored = false,
  }) async {
    final attempt = _attempt;
    if (attempt != null) {
      if (!attempt.validAt(_now()) ||
          attempt.abandoned ||
          (attempt.intent == null &&
              !(attempt.uncertain && attempt.userId != null))) {
        await _saveAttempt(null);
      } else if ((attempt.userId != null &&
              attempt.userId != identity.userId) ||
          (attempt.userId == null && (restored || !_canBindAttempt))) {
        // A session without a confidently attributable return cannot inherit
        // the previous choice, including on a cold start or account switch.
        await _saveAttempt(attempt.requireNewChoice(identity.userId));
      } else if (attempt.userId == null) {
        await _saveAttempt(
          attempt.uncertain
              ? attempt.requireNewChoice(identity.userId)
              : attempt.bind(identity.userId),
        );
      }
      if (!_current(revision)) return;
    }
    _setAuthenticated(identity);
  }

  void _setAuthenticated(AuthenticationIdentity identity) {
    _expiryTimer?.cancel();
    final expiresAt = identity.expiresAt;
    if (expiresAt != null) {
      final remaining = expiresAt.difference(_now());
      if (remaining <= Duration.zero) {
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.sessionExpired),
        );
        return;
      }
      final revision = _revision;
      _expiryTimer = Timer(remaining, () {
        if (_current(revision)) unawaited(_renew(revision));
      });
    }
    final attempt = _attempt;
    state = AuthenticationAuthenticated(
      identity,
      attempt:
          attempt != null &&
              attempt.validAt(_now()) &&
              attempt.userId == identity.userId
          ? attempt
          : null,
    );
  }

  /// The token ran out before the SDK renewed it, for example while the phone
  /// was offline. The session itself may still be good, so the user stays
  /// signed in, on the screen in use and with what was typed there. Until the
  /// session is renewed the server refuses every call, and the screens say
  /// so. Only a server that ended the session ends it here.
  Future<void> _renew(int revision) async {
    try {
      final identity = await ref
          .read(authenticationRepositoryProvider)
          .restoreSession();
      if (!_current(revision)) return;
      if (identity == null) {
        _setSignedOutState();
      } else {
        await _acceptIdentity(identity, revision, restored: true);
      }
    } catch (error) {
      if (!_current(revision)) return;
      final failure = safeAuthenticationFailure(error);
      if (failure.kind != AuthenticationFailureKind.sessionExpired) return;
      _revision++;
      _operation = null;
      _setFailure(failure);
    }
  }

  void _setFailure(AuthenticationFailure failure) {
    state = AuthenticationRecoverableFailure(failure.kind);
  }

  Future<void> signIn(
    AuthenticationProvider provider, {
    RegistrationIntent? intent,
  }) async {
    if (_operation != null ||
        state is AuthenticationInitializing ||
        state is AuthenticationAuthenticated ||
        state is AuthenticationAwaitingProvider ||
        state is AuthenticationProviderAbandoned) {
      return;
    }
    _expiryTimer?.cancel();
    _operation = AuthenticationOperation.signIn;
    final revision = ++_revision;
    state = const AuthenticationInProgress(AuthenticationOperation.signIn);
    try {
      await _attemptReady;
      if (!_current(revision)) return;
      if (_attempt != null && !(_attempt!.abandoned && _attempt!.released)) {
        _setSignedOutState();
        return;
      }
      final attempt = OAuthAttempt(
        startedAt: _now(),
        provider: provider.name,
        intent: intent,
        uncertain: _attempt?.released ?? false,
      );
      await _saveAttempt(attempt);
      if (!_current(revision)) return;
      _canBindAttempt = true;
      await ref.read(authenticationRepositoryProvider).startSignIn(provider);
      if (_current(revision)) {
        if (_attempt?.abandoned == true) {
          _setSignedOutState();
        } else {
          state = AuthenticationAwaitingProvider(provider);
        }
      }
    } catch (error) {
      if (_current(revision)) {
        // The browser might already have opened before a launcher exception.
        if (_attempt != null) {
          try {
            await _saveAttempt(_attempt!.abandon());
          } catch (_) {}
        }
        if (_current(revision)) _setFailure(safeAuthenticationFailure(error));
      }
    } finally {
      if (_current(revision)) _operation = null;
    }
  }

  /// Clears the UI's waiting state; it cannot cancel an already-open browser.
  Future<void> dismissProviderWait() async {
    if (state is! AuthenticationAwaitingProvider) return;
    final revision = ++_revision;
    state = const AuthenticationInProgress(AuthenticationOperation.signIn);
    try {
      final attempt = _attempt;
      if (attempt != null) await _saveAttempt(attempt.abandon());
      if (_current(revision)) _setSignedOutState();
    } catch (_) {
      if (_current(revision)) {
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.unexpected),
        );
      }
    }
  }

  /// User attests the external browser was closed; its late result is still
  /// treated as ambiguous and can never carry a previously chosen intent.
  Future<void> acknowledgeBrowserClosed() async {
    if (state is! AuthenticationProviderAbandoned || _attempt == null) return;
    final revision = ++_revision;
    state = const AuthenticationInProgress(AuthenticationOperation.signIn);
    try {
      await _saveAttempt(_attempt!.release());
      if (_current(revision)) _setSignedOutState();
    } catch (_) {
      if (_current(revision)) {
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.unexpected),
        );
      }
    }
  }

  /// Confirmation only consumes the hint; it never calls a role-changing RPC.
  Future<void> clearRegistrationIntent() async {
    final current = state;
    if (current is! AuthenticationAuthenticated) return;
    final revision = ++_revision;
    try {
      await _saveAttempt(null);
      if (_current(revision)) {
        state = AuthenticationAuthenticated(current.identity);
      }
    } catch (_) {
      if (_current(revision)) {
        _setFailure(
          const AuthenticationFailure(AuthenticationFailureKind.unexpected),
        );
      }
    }
  }

  Future<void> signOut() async {
    if (_operation == AuthenticationOperation.signOut) return;
    _expiryTimer?.cancel();
    _operation = AuthenticationOperation.signOut;
    final revision = ++_revision;
    state = const AuthenticationInProgress(AuthenticationOperation.signOut);
    try {
      await _attemptReady;
      if (_attempt != null) {
        await _saveAttempt(
          _attempt!.userId == null ? _attempt!.abandon() : null,
        );
      }
      await ref.read(authenticationRepositoryProvider).signOut();
      if (_current(revision)) _setSignedOutState();
    } catch (error) {
      if (_current(revision)) _setFailure(safeAuthenticationFailure(error));
    } finally {
      if (_current(revision)) _operation = null;
    }
  }
}
