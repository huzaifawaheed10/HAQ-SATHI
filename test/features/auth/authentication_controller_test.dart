import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';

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
    container = ProviderContainer(
      overrides: [authenticationRepositoryProvider.overrideWithValue(fake)],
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
      expect(fake.signInCalls, 1);
      fake.signInResult!.complete();
      await first;
      await getController().signIn(AuthenticationProvider.facebook);
      expect(fake.signInCalls, 1);
    },
  );

  test('dismissing provider wait allows retry; a later session remains authoritative', () async {
    await settle();
    await getController().signIn(AuthenticationProvider.google);
    getController().dismissProviderWait();
    expect(getState(), isA<AuthenticationUnauthenticated>());
    await getController().signIn(AuthenticationProvider.facebook);
    expect(fake.signInCalls, 2);
    fake.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('user')),
    );
    expect(getState(), isA<AuthenticationAuthenticated>());
    await getController().signIn(AuthenticationProvider.google);
    expect(fake.signInCalls, 2);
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
    expect(
      (getState() as AuthenticationAuthenticated).identity.userId,
      'user-b',
    );
    fake.events.add(const AuthenticationEvent.sessionExpired());
    expect(
      (getState() as AuthenticationRecoverableFailure).failure,
      AuthenticationFailureKind.sessionExpired,
    );
    fake.events.addError(
      const AuthenticationFailure(AuthenticationFailureKind.network),
    );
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
}
