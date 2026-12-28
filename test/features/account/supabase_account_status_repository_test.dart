import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late HttpServer server;
  late SupabaseAccountStatusRepository repository;
  late void Function(HttpResponse response) answer;
  // What is answered to the question about the terms of use.
  void Function(HttpResponse response)? terms;

  setUp(() async {
    terms = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      await request.drain<void>();
      if (request.uri.path.endsWith('has_accepted_terms') && terms != null) {
        terms!(request.response);
      } else {
        answer(request.response);
      }
      await request.response.close();
    });
    final client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    await client.auth.recoverSession(
      jsonEncode({
        'access_token': 'synthetic',
        'token_type': 'bearer',
        'user': {'id': 'u1'},
      }),
    );
    repository = SupabaseAccountStatusRepository(client);
  });

  void Function(HttpResponse) reply(int status, Object body) => (response) {
    response.statusCode = status;
    response.headers.contentType = ContentType.json;
    response.write(jsonEncode(body));
  };

  test('reads the account of the signed-in user', () async {
    answer = reply(200, [
      {
        'account_role_text': 'citizen',
        'is_active': true,
        'lawyer_status': null,
        'required_consent_version': 'v1',
        'has_current_consent': true,
      },
    ]);
    terms = reply(200, false);
    final account = await repository.getMyAccountStatus();
    expect(account.role, AccountRole.citizen);
    expect(account.isActive, isTrue);
    expect(account.hasAcceptedTerms, isFalse);
    terms = reply(200, true);
    expect((await repository.getMyAccountStatus()).hasAcceptedTerms, isTrue);
    terms = reply(503, {'message': 'Synthetic'});
    await expectLater(
      repository.getMyAccountStatus(),
      throwsA(isA<AccountUnanswered>()),
    );
  });

  test('a fault on the way says nothing about the account', () async {
    for (final status in const [500, 502, 503]) {
      answer = reply(status, {'message': 'Synthetic'});
      await expectLater(
        repository.getMyAccountStatus(),
        throwsA(isA<AccountUnanswered>()),
        reason: '$status',
      );
    }
    // Nothing listens any more, as without internet.
    await server.close(force: true);
    await expectLater(
      repository.getMyAccountStatus(),
      throwsA(isA<AccountUnanswered>()),
    );
  });

  test('a refusal and an answer it does not know stay errors', () async {
    answer = reply(403, {'code': '42501', 'message': 'Synthetic'});
    await expectLater(
      repository.getMyAccountStatus(),
      throwsA(isA<PostgrestException>()),
    );
    answer = reply(200, [
      {
        'account_role_text': 'owner',
        'is_active': true,
        'lawyer_status': null,
        'required_consent_version': 'v1',
        'has_current_consent': true,
      },
    ]);
    await expectLater(
      repository.getMyAccountStatus(),
      throwsA(isA<FormatException>()),
    );
  });
}
