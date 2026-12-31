import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/mobile_number.dart';
import 'package:haqsathi/features/auth/domain/oauth_attempt.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:haqsathi/features/auth/presentation/phone_sign_in_controller.dart';

import '../../support/fake_network.dart';
import '../../support/fake_oauth_attempt_store.dart';
import '../../support/fake_phone_sign_in.dart';
import 'authentication_controller_test.dart' show FakeAuthenticationRepository;

final _number = MobileNumber.tryParse('300 1234567')!;
const _all = {
  AuthenticationProvider.google,
  AuthenticationProvider.facebook,
  AuthenticationProvider.phone,
};

void main() {
  late FakeAuthenticationRepository auth;
  late FakePhoneSignIn server;
  late FakeNetwork network;
  late ProviderContainer container;
  var now = DateTime.utc(2026, 12, 30, 12);

  Future<void> start({Set<AuthenticationProvider>? ways = _all}) async {
    now = DateTime.utc(2026, 12, 30, 12);
    auth = FakeAuthenticationRepository();
    server = FakePhoneSignIn();
    server.onSignedIn = () => auth.events.add(
      const AuthenticationEvent.authenticated(AuthenticationIdentity('person')),
    );
    network = FakeNetwork();
    container = ProviderContainer(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        oauthClockProvider.overrideWithValue(() => now),
        ...network.overrides,
        ...server.overrides(ways: ways),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(auth.events.close);
    container
      ..listen(authenticationControllerProvider, (_, _) {})
      ..listen(phoneSignInProvider, (_, _) {});
    await pumpEventQueue();
  }

  PhoneSignInState state() => container.read(phoneSignInProvider);
  PhoneSignInController controller() =>
      container.read(phoneSignInProvider.notifier);

  test('a code is sent, and the next one after a minute', () async {
    await start();
    expect(state().sentTo, isNull);
    expect(state().waitAt(now), Duration.zero);

    await controller().sendCode(_number);
    expect(server.sent, [_number]);
    expect(state().sentTo, _number);
    expect(state().failure, isNull);
    expect(state().waitAt(now), const Duration(seconds: 60));
    expect(
      state().waitAt(now.add(const Duration(seconds: 59))),
      const Duration(seconds: 1),
    );
    expect(state().waitAt(now.add(const Duration(minutes: 2))), Duration.zero);
  });

  test('two taps send one code', () async {
    await start();
    server.answer = Completer<void>();
    final first = controller().sendCode(_number);
    final second = controller().sendCode(_number);
    await pumpEventQueue();
    expect(state().busy, isTrue);
    server.answer!.complete();
    await first;
    await second;
    expect(server.sent, hasLength(1));
    expect(state().busy, isFalse);
  });

  test('while phone numbers are switched off, no SMS is asked for', () async {
    await start(ways: {AuthenticationProvider.google});
    await controller().sendCode(_number);
    expect(server.sent, isEmpty);
    expect(state().failure, AuthenticationFailureKind.notSetUp);
    expect(state().sentTo, isNull);
  });

  test('it tries when the server did not say which ways are on', () async {
    await start(ways: null);
    server.sendFails = AuthenticationFailureKind.notSetUp;
    await controller().sendCode(_number);
    expect(server.sent, hasLength(1));
    expect(state().failure, AuthenticationFailureKind.notSetUp);
    expect(state().sentTo, isNull);
  });

  test('without internet nothing is sent', () async {
    await start();
    network.online = false;
    await controller().sendCode(_number);
    expect(server.sent, isEmpty);
    expect(state().failure, AuthenticationFailureKind.network);
  });

  test('a code that could not be sent again leaves the last one', () async {
    await start();
    await controller().sendCode(_number);
    now = now.add(const Duration(minutes: 1));
    server.sendFails = AuthenticationFailureKind.rateLimited;
    await controller().sendCode(_number);
    expect(state().sentTo, _number);
    expect(state().failure, AuthenticationFailureKind.rateLimited);
  });

  test('the right code signs in with what was chosen and typed', () async {
    await start();
    await controller().sendCode(_number);
    await controller().signIn(
      _number,
      '123456',
      name: 'Synthetic Name',
      intent: RegistrationIntent.lawyer,
    );
    await pumpEventQueue();
    expect(server.tried, [(_number, '123456')]);
    expect(state().verified, isTrue);
    final signedIn = container.read(
      authenticationControllerProvider,
    ) as AuthenticationAuthenticated;
    expect(signedIn.identity.userId, 'person');
    expect(signedIn.attempt?.name, 'Synthetic Name');
    expect(signedIn.attempt?.intent, RegistrationIntent.lawyer);
  });

  test('a wrong code says so and can be corrected', () async {
    await start();
    await controller().sendCode(_number);
    server.signInFails = AuthenticationFailureKind.wrongCode;
    await controller().signIn(_number, '111111', name: 'Synthetic Name');
    expect(state().failure, AuthenticationFailureKind.wrongCode);
    expect(state().verified, isFalse);
    expect(state().sentTo, _number);

    controller().forgetFailure();
    expect(state().failure, isNull);

    server.signInFails = null;
    await controller().signIn(_number, '123456', name: 'Synthetic Name');
    expect(state().verified, isTrue);
  });
}
