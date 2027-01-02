import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/supabase_email_sign_in_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';

import '../../support/auth_server.dart';

void main() {
  group('the server', () {
    late AuthServer server;
    late SupabaseEmailSignInRepository email;
    setUp(() async {
      server = await AuthServer.start();
      email = SupabaseEmailSignInRepository(server.client);
    });
    tearDown(() => server.stop());

    for (final (code, kind) in [
      ('user_already_exists', AuthenticationFailureKind.emailTaken),
      ('weak_password', AuthenticationFailureKind.weakPassword),
      ('email_address_invalid', AuthenticationFailureKind.wrongEmail),
    ]) {
      test('says $code', () async {
        server.fails('/auth/v1/signup', 422, code);
        await expectLater(
          email.signUp('name@example.com', 'long enough'),
          throwsA(
            isA<AuthenticationFailure>().having((it) => it.kind, 'kind', kind),
          ),
        );
      });
    }

    group('a new password', () {
      const session = {
        'access_token': 'synthetic',
        'token_type': 'bearer',
        'expires_in': 3600,
        'refresh_token': 'synthetic',
        'user': {
          'id': 'person',
          'aud': 'authenticated',
          'created_at': '2026-12-30T00:00:00Z',
          'app_metadata': <String, Object>{},
          'user_metadata': <String, Object>{},
        },
      };
      Future<void> reset() =>
          email.resetPassword('name@example.com', '123456', 'long enough');
      Matcher fails(AuthenticationFailureKind kind) => throwsA(
        isA<AuthenticationFailure>().having((it) => it.kind, 'kind', kind),
      );

      test(
        'signs in only when it is saved, and the code is asked for once',
        () async {
          server.answers['/auth/v1/verify'] = (200, session);
          server.answers['/auth/v1/token'] = (200, session);
          server.fails('/auth/v1/user', 422, 'weak_password');
          await expectLater(
            reset(),
            fails(AuthenticationFailureKind.weakPassword),
          );
          expect(server.client.auth.currentSession, isNull);

          server.answers['/auth/v1/user'] = (200, session['user']!);
          await reset();
          expect(server.client.auth.currentSession, isNotNull);
          final ways = [for (final it in server.asked) it.way];
          expect(
            ways.where((it) => it == 'POST /auth/v1/verify'),
            hasLength(1),
          );
          expect(server.asked.first.body['type'], 'recovery');
        },
      );

      test('a wrong or old code', () async {
        server.fails('/auth/v1/verify', 403, 'otp_expired');
        await expectLater(reset(), fails(AuthenticationFailureKind.wrongCode));
      });
    });

    test('without a session the account still waits for an email', () async {
      server.answers['/auth/v1/signup'] = (
        200,
        {
          'id': 'person',
          'aud': 'authenticated',
          'created_at': '2026-12-30T00:00:00Z',
          'app_metadata': <String, Object>{},
          'user_metadata': <String, Object>{},
        },
      );
      await expectLater(
        email.signUp('name@example.com', 'long enough'),
        throwsA(
          isA<AuthenticationFailure>().having(
            (it) => it.kind,
            'kind',
            AuthenticationFailureKind.emailNotConfirmed,
          ),
        ),
      );
      expect(server.asked.single.body['email'], 'name@example.com');
    });
  });
}
