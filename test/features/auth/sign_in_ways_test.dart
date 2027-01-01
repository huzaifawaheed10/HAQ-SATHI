import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/supabase_sign_in_ways_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';

import '../../support/auth_server.dart';

void main() {
  late AuthServer server;
  late SupabaseSignInWaysRepository ways;

  setUp(() async {
    server = await AuthServer.start();
    ways = SupabaseSignInWaysRepository(server.client);
  });
  tearDown(() => server.stop());

  test('asks the server which ways are switched on', () async {
    server.answers['/auth/v1/settings'] = (
      200,
      {
        'external': {
          'google': true,
          'facebook': false,
          'phone': false,
          'email': true,
        },
        'disable_signup': false,
      },
    );
    expect(await ways.switchedOn(), {
      AuthenticationProvider.google,
      AuthenticationProvider.email,
    });
    final asked = server.asked.single;
    expect(asked.way, 'GET /auth/v1/settings');
    expect(asked.key, AuthServer.key);
  });

  test('knows every way once it is switched on', () async {
    server.answers['/auth/v1/settings'] = (
      200,
      {
        'external': {
          'google': true,
          'facebook': true,
          'phone': true,
          'email': true,
        },
      },
    );
    expect(await ways.switchedOn(), AuthenticationProvider.values.toSet());
  });

  test('does not guess when the answer is of no use', () async {
    for (final answer in [
      (500, 'no'),
      (200, 'no'),
      (200, <String, Object>{}),
      (200, <Object>[]),
    ]) {
      server.answers['/auth/v1/settings'] = answer;
      await expectLater(
        ways.switchedOn(),
        throwsA(isA<AuthenticationFailure>()),
        reason: '$answer',
      );
    }
  });

  test('without a connection it says so', () async {
    await server.stop();
    await expectLater(
      ways.switchedOn(),
      throwsA(
        isA<AuthenticationFailure>().having(
          (failure) => failure.kind,
          'kind',
          AuthenticationFailureKind.network,
        ),
      ),
    );
    server = await AuthServer.start();
  });
}
