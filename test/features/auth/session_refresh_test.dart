import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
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
