import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/domain/oauth_attempt.dart';

import '../../support/fake_oauth_attempt_store.dart';

final class FakeAuthenticationRepository implements AuthenticationRepository {
  final events = StreamController<AuthenticationEvent>.broadcast(sync: true);
  Completer<AuthenticationIdentity?>? restore;
  Completer<void>? signInResult;
  Completer<void>? signOutResult;
  AuthenticationFailure? signInFailure;
  AuthenticationFailure? signOutFailure;
  int signInCalls = 0;
  int signOutCalls = 0;

  @override
  Stream<AuthenticationEvent> get changes => events.stream;

  @override
  Future<AuthenticationIdentity?> restoreSession() =>
      restore?.future ?? Future.value();

  @override
  Future<void> startSignIn(AuthenticationProvider provider) async {
    signInCalls++;
    if (signInFailure case final failure?) throw failure;
    await signInResult?.future;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    if (signOutFailure case final failure?) throw failure;
    await signOutResult?.future;
  }
}

void main() {
  late FakeAuthenticationRepository fake;
  late FakeOAuthAttemptStore store;
  late ProviderContainer container;
  late ProviderSubscription<AuthenticationState> subscription;
  var disposed = false;

  Future<void> settle() => Future<void>.delayed(Duration.zero);
  AuthenticationState getState() =>
      container.read(authenticationControllerProvider);
  AuthenticationController getController() =>
      container.read(authenticationControllerProvider.notifier);

  setUp(() {
    disposed = false;
    fake = FakeAuthenticationRepository();
    store = FakeOAuthAttemptStore();
    container = ProviderContainer(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(fake),
        oauthAttemptStoreProvider.overrideWithValue(store),
      ],
    );
    subscription = container.listen(
      authenticationControllerProvider,
      (previous, next) {},
      fireImmediately: true,
    );
  });

  tearDown(() async {
    if (!disposed) {
      subscription.close();
      container.dispose();
    }
    await fake.events.close();
  });

  test('starts initializing and restores an absent session', () async {
    fake.restore = Completer<AuthenticationIdentity?>();
    container.invalidate(authenticationControllerProvider);
    expect(getState(), isA<AuthenticationInitializing>());
    fake.restore!.complete(null);
    await settle();
    expect(getState(), isA<AuthenticationUnauthenticated>());
  });

  test('restores a session identity without asserting a role', () async {
    fake.restore = Completer<AuthenticationIdentity?>();
    // Rebuild so this test controls the restore started by the provider.
    container.invalidate(authenticationControllerProvider);
    getState();
    fake.restore!.complete(const AuthenticationIdentity('synthetic-user'));
    await settle();
    expect(
      (getState() as AuthenticationAuthenticated).identity.userId,
      'synthetic-user',
    );
  });

  test(
    'provider launch alone does not imply sign-in or registration',
    () async {
      await settle();
      await getController().signIn(AuthenticationProvider.google);
      expect(getState(), isA<AuthenticationAwaitingProvider>());
      expect(fake.signInCalls, 1);
      fake.events.add(
        const AuthenticationEvent.authenticated(
          AuthenticationIdentity('new-user'),
        ),
      );
      await settle();
      expect(getState(), isA<AuthenticationAuthenticated>());
    },
  );

  test('network and provider launch failures are recoverable', () async {
    await settle();
    fake.signInFailure = const AuthenticationFailure(
      AuthenticationFailureKind.network,
    );
    await getController().signIn(AuthenticationProvider.facebook);
    expect(
      (getState() as AuthenticationRecoverableFailure).failure,
      AuthenticationFailureKind.network,
    );
    expect(store.value?.abandoned, isTrue);
  });

  test('a provider launch failure is mapped safely', () async {
    await settle();
    fake.signInFailure = const AuthenticationFailure(
      AuthenticationFailureKind.providerUnavailable,
    );
    await getController().signIn(AuthenticationProvider.google);
    expect(
      (getState() as AuthenticationRecoverableFailure).failure,
      AuthenticationFailureKind.providerUnavailable,
    );
  });

  test(
    'prevents duplicate provider launches while pending and awaiting',
    () async {
      await settle();
      fake.signInResult = Completer<void>();
      final first = getController().signIn(AuthenticationProvider.google);
      expect(getState(), isA<AuthenticationInProgress>());
      await getController().signIn(AuthenticationProvider.google);
      await settle();
      expect(fake.signInCalls, 1);
      fake.signInResult!.complete();
      await first;
      await getController().signIn(AuthenticationProvider.facebook);
      expect(fake.signInCalls, 1);
    },
  );

  test('dismissing provider wait blocks retry; a later session remains authoritative', () async {
    await settle();
    await getController().signIn(AuthenticationProvider.google);
    await getController().dismissProviderWait();
    expect(getState(), isA<AuthenticationProviderAbandoned>());
    await getController().signIn(AuthenticationProvider.facebook);
    expect(fake.signInCalls, 1);
    fake.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user')),
    );
    await settle();
    expect(getState(), isA<AuthenticationAuthenticated>());
    await getController().signIn(AuthenticationProvider.google);
    expect(fake.signInCalls, 1);
  });

  test('new auth event beats an older restoration result', () async {
    fake.restore = Completer<AuthenticationIdentity?>();
    container.invalidate(authenticationControllerProvider);
    getState();
    fake.events.add(
      const AuthenticationEvent.authenticated(
        AuthenticationIdentity('new-user'),
      ),
    );
    fake.restore!.complete(const AuthenticationIdentity('old-user'));
    await settle();
    expect(
      (getState() as AuthenticationAuthenticated).identity.userId,
      'new-user',
    );
  });

  test('sign-out supersedes a pending provider launch response', () async {
    await settle();
    fake.signInResult = Completer<void>();
    final first = getController().signIn(AuthenticationProvider.google);
    await getController().signOut();
    expect(getState(), isA<AuthenticationUnauthenticated>());
    fake.signInResult!.complete();
    await first;
    expect(getState(), isA<AuthenticationUnauthenticated>());
  });

  test('sign-out failure is safe and duplicate sign-out is blocked', () async {
    await settle();
    fake.signOutResult = Completer<void>();
    final first = getController().signOut();
    await getController().signOut();
    expect(fake.signOutCalls, 1);
    fake.signOutResult!.completeError(
      const AuthenticationFailure(AuthenticationFailureKind.network),
    );
    await first;
    expect(
      (getState() as AuthenticationRecoverableFailure).failure,
      AuthenticationFailureKind.network,
    );
  });

  test('signed-out event wins over a later failed sign-out response', () async {
    await settle();
    fake.signOutResult = Completer<void>();
    final first = getController().signOut();
    fake.events.add(const AuthenticationEvent.signedOut());
    fake.signOutResult!.completeError(
      const AuthenticationFailure(AuthenticationFailureKind.network),
    );
    await first;
    expect(getState(), isA<AuthenticationUnauthenticated>());
  });

  test('refresh, expiration and stream failure update state safely', () async {
    await settle();
    fake.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-a')),
    );
    fake.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user-b')),
    );
    await settle();
    expect(
      (getState() as AuthenticationAuthenticated).identity.userId,
      'user-b',
    );
    fake.events.add(const AuthenticationEvent.sessionExpired());
    await settle();
    expect(
      (getState() as AuthenticationRecoverableFailure).failure,
      AuthenticationFailureKind.sessionExpired,
    );
    fake.events.addError(
      const AuthenticationFailure(AuthenticationFailureKind.network),
    );
    await settle();
    expect(
      (getState() as AuthenticationRecoverableFailure).failure,
      AuthenticationFailureKind.network,
    );
  });

  test('expired restored identity is not treated as authenticated', () async {
    fake.restore = Completer<AuthenticationIdentity?>();
    container.invalidate(authenticationControllerProvider);
    getState();
    fake.restore!.complete(
      AuthenticationIdentity(
        'expired-user',
        expiresAt: DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
      ),
    );
    await settle();
    expect(
      (getState() as AuthenticationRecoverableFailure).failure,
      AuthenticationFailureKind.sessionExpired,
    );
  });

  test('provider disposal cancels its auth stream subscription', () async {
    await settle();
    expect(fake.events.hasListener, isTrue);
    subscription.close();
    container.dispose();
    disposed = true;
    await settle();
    expect(fake.events.hasListener, isFalse);
  });

  for (final intent in RegistrationIntent.values) {
    test(
      'persists and binds a $intent intent only to the returned identity',
      () async {
        await settle();
        await getController().signIn(
          AuthenticationProvider.google,
          intent: intent,
        );
        expect(store.value?.intent, intent);
        expect(store.value?.userId, isNull);
        fake.events.add(
          const AuthenticationEvent.authenticated(
            AuthenticationIdentity('synthetic-a'),
          ),
        );
        await settle();
        final signedIn = getState() as AuthenticationAuthenticated;
        expect(signedIn.attempt?.intent, intent);
        expect(signedIn.attempt?.userId, 'synthetic-a');
        await getController().clearRegistrationIntent();
        expect(store.value, isNull);
        expect((getState() as AuthenticationAuthenticated).attempt, isNull);
      },
    );
  }

  test('abandoned choice is removed before a late session and a second launch is blocked', () async {
    await settle();
    await getController().signIn(
      AuthenticationProvider.google,
      intent: RegistrationIntent.lawyer,
    );
    await getController().dismissProviderWait();
    expect(store.value?.abandoned, isTrue);
    expect(store.value?.intent, isNull);
    await getController().signIn(AuthenticationProvider.facebook);
    expect(fake.signInCalls, 1);
    fake.events.add(
      const AuthenticationEvent.authenticated(
        AuthenticationIdentity('synthetic-late'),
      ),
    );
    await settle();
    expect((getState() as AuthenticationAuthenticated).attempt, isNull);
    expect(store.value, isNull);
  });

  test('restart while waiting retains a valid hint; subsequent session can bind it', () async {
    await settle();
    await getController().signIn(
      AuthenticationProvider.google,
      intent: RegistrationIntent.citizen,
    );
    container.invalidate(authenticationControllerProvider);
    getState();
    await settle();
    expect(getState(), isA<AuthenticationAwaitingProvider>());
    fake.events.add(
      const AuthenticationEvent.authenticated(
        AuthenticationIdentity('synthetic-after-restart'),
      ),
    );
    await settle();
    expect(
      (getState() as AuthenticationAuthenticated).attempt?.intent,
      RegistrationIntent.citizen,
    );
  });

  test('ambiguous restored session clears an unbound hint', () async {
    await settle();
    store.value = OAuthAttempt(
      startedAt: DateTime.now().toUtc(),
      provider: 'google',
      intent: RegistrationIntent.lawyer,
    );
    fake.restore = Completer<AuthenticationIdentity?>();
    container.invalidate(authenticationControllerProvider);
    getState();
    fake.restore!.complete(const AuthenticationIdentity('already-signed-in'));
    await settle();
    expect((getState() as AuthenticationAuthenticated).attempt?.intent, isNull);
    expect(store.value?.uncertain, isTrue);
  });

  test(
    'expired hint is cleared while the browser safety lock remains',
    () async {
      await settle();
      store.value = OAuthAttempt(
        startedAt: DateTime.now().toUtc().subtract(const Duration(minutes: 31)),
        provider: 'google',
        intent: RegistrationIntent.lawyer,
      );
      container.invalidate(authenticationControllerProvider);
      getState();
      await settle();
      expect(store.value?.intent, isNull);
      expect(store.value?.abandoned, isTrue);
      expect(getState(), isA<AuthenticationProviderAbandoned>());
    },
  );

  test('a later flow after a closed-browser acknowledgement requires a fresh choice', () async {
    await settle();
    await getController().signIn(
      AuthenticationProvider.google,
      intent: RegistrationIntent.lawyer,
    );
    await getController().dismissProviderWait();
    await getController().acknowledgeBrowserClosed();
    expect(getState(), isA<AuthenticationUnauthenticated>());
    await getController().signIn(
      AuthenticationProvider.facebook,
      intent: RegistrationIntent.citizen,
    );
    expect(store.value?.uncertain, isTrue);
    fake.events.add(
      const AuthenticationEvent.authenticated(
        AuthenticationIdentity('ambiguous-return'),
      ),
    );
    await settle();
    final hint = (getState() as AuthenticationAuthenticated).attempt;
    expect(hint?.intent, isNull);
    expect(hint?.uncertain, isTrue);
    expect(hint?.userId, 'ambiguous-return');
  });

  test(
    'account switch discards a hint bound to the previous identity',
    () async {
      await settle();
      await getController().signIn(
        AuthenticationProvider.google,
        intent: RegistrationIntent.lawyer,
      );
      fake.events.add(
        const AuthenticationEvent.authenticated(
          AuthenticationIdentity('synthetic-a'),
        ),
      );
      await settle();
      fake.events.add(
        const AuthenticationEvent.authenticated(
          AuthenticationIdentity('synthetic-b'),
        ),
      );
      await settle();
      expect(
        (getState() as AuthenticationAuthenticated).identity.userId,
        'synthetic-b',
      );
      expect(
        (getState() as AuthenticationAuthenticated).attempt?.intent,
        isNull,
      );
      expect(store.value?.uncertain, isTrue);
    },
  );

  test('ordinary sign in has no registration choice', () async {
    await settle();
    await getController().signIn(AuthenticationProvider.facebook);
    fake.events.add(
      const AuthenticationEvent.authenticated(
        AuthenticationIdentity('existing-user'),
      ),
    );
    await settle();
    expect((getState() as AuthenticationAuthenticated).attempt, isNull);
    expect(store.value, isNull);
  });

  test(
    'a refresh event cannot attribute an unbound registration choice',
    () async {
      await settle();
      await getController().signIn(
        AuthenticationProvider.google,
        intent: RegistrationIntent.lawyer,
      );
      fake.events.add(
        const AuthenticationEvent.authenticated(
          AuthenticationIdentity('synthetic-refresh'),
          isSignIn: false,
        ),
      );
      await settle();
      final attempt = (getState() as AuthenticationAuthenticated).attempt;
      expect(attempt?.intent, isNull);
      expect(attempt?.uncertain, isTrue);
    },
  );

  test('a failed durable write never launches the provider', () async {
    await settle();
    store.failWrites = true;
    await getController().signIn(
      AuthenticationProvider.google,
      intent: RegistrationIntent.lawyer,
    );
    expect(fake.signInCalls, 0);
    expect(getState(), isA<AuthenticationRecoverableFailure>());
  });

  test(
    'the intent expires at exactly 30 minutes and rejects a future clock',
    () {
      final now = DateTime.utc(2026, 12, 16, 12);
      final attempt = OAuthAttempt(
        startedAt: now,
        provider: 'google',
        intent: RegistrationIntent.citizen,
      );
      expect(
        attempt.validAt(now.add(const Duration(minutes: 29, seconds: 59))),
        isTrue,
      );
      expect(attempt.validAt(now.add(const Duration(minutes: 30))), isFalse);
      expect(
        attempt.validAt(now.subtract(const Duration(seconds: 1))),
        isFalse,
      );
    },
  );
}
