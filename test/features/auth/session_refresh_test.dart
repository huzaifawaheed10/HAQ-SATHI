import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';

import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';

void main() {
  late FakeCitizenSession session;
  late ProviderContainer container;
  late List<AuthenticationState> states;

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  AuthenticationAuthenticated signedIn() =>
      container.read(authenticationControllerProvider)
          as AuthenticationAuthenticated;

  setUp(() async {
    session = FakeCitizenSession();
    container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(session),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
      ],
    );
    states = [];
    container.listen(
      authenticationControllerProvider,
      (_, next) => states.add(next),
      fireImmediately: true,
    );
    await settle();
    // The fake restores a session for the user 'first'.
    expect(signedIn().identity.userId, 'first');
    states.clear();
  });
  tearDown(() => session.events.close());

  test(
    'a token refresh for the signed-in user never passes through initializing',
    () async {
      final renewed = DateTime.now().toUtc().add(const Duration(hours: 1));
      session.events.add(
        AuthenticationEvent.authenticated(
          AuthenticationIdentity('first', expiresAt: renewed),
          isSignIn: false,
        ),
      );
      await settle();
      expect(states.whereType<AuthenticationInitializing>(), isEmpty);
      expect(signedIn().identity.userId, 'first');
      expect(signedIn().identity.expiresAt, renewed);
    },
  );

  group('when the token runs out,', () {
    /// The token of the signed-in user ends within a moment.
    Future<void> runOut() async {
      session.renewToken(
        // Long enough to be read before it ends, on a busy computer too.
        expiresAt: DateTime.now().add(const Duration(milliseconds: 200)),
      );
      await settle();
      states.clear();
      await Future<void>.delayed(const Duration(milliseconds: 260));
      await settle();
    }

    test('a session that can be renewed goes on', () async {
      await runOut();
      expect(states.whereType<AuthenticationRecoverableFailure>(), isEmpty);
      expect(states.whereType<AuthenticationInitializing>(), isEmpty);
      expect(signedIn().identity.userId, 'first');
    });

    test('no answer from the server ends nothing', () async {
      session.restoreError = const AuthenticationFailure(
        AuthenticationFailureKind.network,
      );
      await runOut();
      expect(states, isEmpty);
      expect(signedIn().identity.userId, 'first');

      // The SDK renews the session once the internet is back.
      final renewed = DateTime.now().toUtc().add(const Duration(hours: 1));
      session.renewToken(expiresAt: renewed);
      await settle();
      expect(signedIn().identity.expiresAt, renewed);
      expect(states.whereType<AuthenticationInitializing>(), isEmpty);
    });

    test('a session the server ended asks to sign in again', () async {
      session.restoreError = const AuthenticationFailure(
        AuthenticationFailureKind.sessionExpired,
      );
      await runOut();
      expect(
        container.read(authenticationControllerProvider),
        isA<AuthenticationRecoverableFailure>().having(
          (state) => state.failure,
          'failure',
          AuthenticationFailureKind.sessionExpired,
        ),
      );
    });

    test('a sign-out while it is being renewed wins', () async {
      session.restoreDelay = const Duration(milliseconds: 40);
      session.renewToken(
        expiresAt: DateTime.now().add(const Duration(milliseconds: 10)),
      );
      await settle();
      await Future<void>.delayed(const Duration(milliseconds: 25));
      session.events.add(const AuthenticationEvent.signedOut());
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(
        container.read(authenticationControllerProvider),
        isA<AuthenticationUnauthenticated>(),
      );
    });
  });

  // The SDK reports a renewal that found no internet as an error, every ten
  // seconds. It reports what a sign-in link says in the same way, and any app
  // or web page can open such a link.
  group('an error from the SDK keeps a signed-in user signed in:', () {
    for (final (name, kind) in [
      ('a renewal without internet', AuthenticationFailureKind.network),
      (
        'a link that says the session ended',
        AuthenticationFailureKind.sessionExpired,
      ),
      ('a link with an error', AuthenticationFailureKind.unexpected),
    ]) {
      test(name, () async {
        session.events.addError(AuthenticationFailure(kind));
        await settle();
        expect(states, isEmpty);
        expect(signedIn().identity.userId, 'first');
      });
    }

    test('and the end of the token is still handled', () async {
      session.renewToken(
        expiresAt: DateTime.now().add(const Duration(milliseconds: 40)),
      );
      await settle();
      session.events.addError(
        const AuthenticationFailure(AuthenticationFailureKind.network),
      );
      session.restoreError = const AuthenticationFailure(
        AuthenticationFailureKind.sessionExpired,
      );
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(
        container.read(authenticationControllerProvider),
        isA<AuthenticationRecoverableFailure>(),
      );
    });

    test('and a server that ended the session still ends it', () async {
      session.events.addError(
        const AuthenticationFailure(AuthenticationFailureKind.network),
      );
      session.events.add(const AuthenticationEvent.sessionExpired());
      await settle();
      expect(
        container.read(authenticationControllerProvider),
        isA<AuthenticationRecoverableFailure>(),
      );
    });
  });

  test('a refresh that names another user starts again', () async {
    session.events.add(
      const AuthenticationEvent.authenticated(
        AuthenticationIdentity('second'),
        isSignIn: false,
      ),
    );
    await settle();
    expect(states.first, isA<AuthenticationInitializing>());
    expect(signedIn().identity.userId, 'second');
  });

  test('a new sign-in for the same user starts again', () async {
    session.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('first')),
    );
    await settle();
    expect(states.first, isA<AuthenticationInitializing>());
    expect(signedIn().identity.userId, 'first');
  });
}
