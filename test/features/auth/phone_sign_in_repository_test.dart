import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/data/supabase_phone_sign_in_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/mobile_number.dart';

import '../../support/auth_server.dart';

final _number = MobileNumber.tryParse('300 1234567')!;

String _part(Map<String, Object> data) =>
    base64Url.encode(utf8.encode(jsonEncode(data))).replaceAll('=', '');

/// What the server says when the code was right.
Map<String, Object> _session() {
  final ends = DateTime.now().add(const Duration(hours: 1));
  final token = [
    _part({'alg': 'HS256', 'typ': 'JWT'}),
    _part({'sub': 'person', 'exp': ends.millisecondsSinceEpoch ~/ 1000}),
    'signature',
  ].join('.');
  return {
    'access_token': token,
    'token_type': 'bearer',
    'expires_in': 3600,
    'refresh_token': 'refresh',
    'user': {
      'id': 'person',
      'aud': 'authenticated',
      'role': 'authenticated',
      'phone': '923001234567',
      'created_at': '2026-12-30T00:00:00Z',
      'app_metadata': {'provider': 'phone'},
      'user_metadata': <String, Object>{},
    },
  };
}

void main() {
  late AuthServer server;
  late SupabasePhoneSignInRepository phone;

  setUp(() async {
    server = await AuthServer.start();
    phone = SupabasePhoneSignInRepository(server.client);
  });
  tearDown(() => server.stop());

  Matcher failsWith(AuthenticationFailureKind kind) => throwsA(
    isA<AuthenticationFailure>().having((it) => it.kind, 'kind', kind),
  );

  test('asks for a code by SMS, and sends nothing but the number', () async {
    server.answers['/auth/v1/otp'] = (200, {});
    await phone.sendCode(_number);

    final asked = server.asked.single;
    expect(asked.way, 'POST /auth/v1/otp');
    expect(asked.body['phone'], '+923001234567');
    expect(asked.body['channel'], 'sms');
    expect(asked.body['create_user'], isTrue);
    expect(asked.body['data'], isEmpty);
  });

  test('a right code signs in', () async {
    server.answers['/auth/v1/verify'] = (200, _session());
    final events = <AuthenticationEvent>[];
    final listening = SupabaseAuthenticationRepository(server.client).changes
        .listen(events.add);
    await phone.signIn(_number, '123456');
    await pumpEventQueue();
    await listening.cancel();

    final asked = server.asked.single;
    expect(asked.way, 'POST /auth/v1/verify');
    expect(asked.body['phone'], '+923001234567');
    expect(asked.body['token'], '123456');
    expect(asked.body['type'], 'sms');
    expect(events.single.identity?.userId, 'person');
    expect(events.single.isSignIn, isTrue);
  });

  for (final (what, status, code, kind) in [
    (
      'phone sign-in that is switched off',
      400,
      'phone_provider_disabled',
      AuthenticationFailureKind.notSetUp,
    ),
    (
      'a second code within a minute',
      429,
      'over_sms_send_rate_limit',
      AuthenticationFailureKind.rateLimited,
    ),
    (
      'an SMS that could not be sent',
      422,
      'sms_send_failed',
      AuthenticationFailureKind.smsNotSent,
    ),
    (
      'a number the server does not take',
      400,
      'validation_failed',
      AuthenticationFailureKind.smsNotSent,
    ),
  ]) {
    test('$what has its own message', () async {
      server.fails('/auth/v1/otp', status, code);
      await expectLater(phone.sendCode(_number), failsWith(kind));
    });
  }

  test('a wrong or an old code has its own message', () async {
    server.fails('/auth/v1/verify', 403, 'otp_expired');
    await expectLater(
      phone.signIn(_number, '123456'),
      failsWith(AuthenticationFailureKind.wrongCode),
    );
    server.fails('/auth/v1/verify', 400, 'validation_failed');
    await expectLater(
      phone.signIn(_number, '123456'),
      failsWith(AuthenticationFailureKind.wrongCode),
    );
  });

  test('without a connection it says so', () async {
    await server.stop();
    await expectLater(
      phone.sendCode(_number),
      failsWith(AuthenticationFailureKind.network),
    );
    server = await AuthServer.start();
  });
}
