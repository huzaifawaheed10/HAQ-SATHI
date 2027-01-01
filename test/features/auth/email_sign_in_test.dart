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
