import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final class _Attempts extends RequestAttemptStore {
  final keys = <String, String>{};

  @override
  Future<String?> read(String owner, String lawyer) async =>
      keys['$owner/$lawyer'];

  @override
  Future<void> write(String owner, String lawyer, String key) async =>
      keys['$owner/$lawyer'] = key;

  @override
  Future<void> remove(String owner, String lawyer) async =>
      keys.remove('$owner/$lawyer');
}

void main() {
  late ConsultationRepository repository;
  late _Attempts attempts;

  /// What the server answers to a request that is sent, and the requests it
  /// holds when the app looks for one.
  late (int status, Object? body) sending;
  late List<Object> held;
  final sent = <Map<String, dynamic>>[];

  setUp(() async {
    sent.clear();
    held = [];
    attempts = _Attempts();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final body = await utf8.decodeStream(request);
      final (int status, Object? answer) = request.method == 'POST'
          ? sending
          : (200, held);
      if (request.method == 'POST') {
        sent.add(jsonDecode(body) as Map<String, dynamic>);
      }
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(answer));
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
        'user': {'id': 'c1'},
      }),
    );
    repository = ConsultationRepository(client, attempts: attempts);
  });

  Future<RequestOutcome> send([String text = 'My deposit']) =>
      repository.submit('c1', 'l1', 'legal_issue', text);

  const refusal = {'code': '42501', 'message': 'Synthetic'};

  test('a request that arrived leaves no attempt behind', () async {
    sending = (200, 'r1');
    expect(await send(), RequestOutcome.sent);
    expect(sent.single['p_description'], 'My deposit');
    expect(sent.single['p_citizen_shares_phone'], isFalse);
    expect(attempts.keys, isEmpty);
  });

  test(
    'the chosen articles and the choice about the phone go with it',
    () async {
      sending = (200, 'r1');
      await repository.submit(
        'c1',
        'l1',
        'legal_issue',
        'My deposit',
        articles: ['23', '24'],
        sharePhone: true,
      );
      expect(sent.single['p_article_numbers'], ['23', '24']);
      expect(sent.single['p_citizen_shares_phone'], isTrue);
    },
  );

  test('a refused request was not sent, and the next one is new', () async {
    sending = (403, refusal);
    await expectLater(send(), throwsA(isA<RequestRefused>()));
    expect(attempts.keys, isEmpty);

    sending = (200, 'r1');
    await send('Another text');
    expect(sent.last['p_idempotency_key'], isNot(sent[0]['p_idempotency_key']));
  });

  test('without a clear answer the same request can be sent again', () async {
    sending = (502, {'message': 'Synthetic'});
    await expectLater(send(), throwsA(isNot(isA<RequestRefused>())));
    expect(attempts.keys, hasLength(1));

    sending = (200, 'r1');
    expect(await send(), RequestOutcome.sent);
    // The key tells the server that it is the same request.
    expect(sent[1]['p_idempotency_key'], sent[0]['p_idempotency_key']);
  });

  test('a changed text says so when the first one had arrived', () async {
    sending = (502, {'message': 'Synthetic'});
    await expectLater(send(), throwsA(anything));

    // The server holds the first request, and refuses its key for other text.
    sending = (400, {'code': '22023', 'message': 'Synthetic'});
    held = [
      {'id': 'r1', 'lawyer_id': 'l1'},
    ];
    expect(await send('Another text'), RequestOutcome.earlierArrived);
    expect(attempts.keys, isEmpty);
  });

  test('a second try that is refused was not sent either', () async {
    sending = (502, {'message': 'Synthetic'});
    await expectLater(send(), throwsA(anything));
    sending = (403, refusal);
    await expectLater(send(), throwsA(isA<RequestRefused>()));
    expect(attempts.keys, isEmpty);
  });
}
