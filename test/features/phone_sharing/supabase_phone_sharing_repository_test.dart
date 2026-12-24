import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _row = <String, Object?>{
  'can_share': true,
  'has_phone': true,
  'shares_phone': false,
  'other_phone': '+000000321',
};

void main() {
  late SupabaseClient client;
  late SupabasePhoneSharingRepository repository;
  late Future<void> Function(HttpRequest request) answer;
  late Future<void> Function(HttpRequest request) canEnd;
  final requests =
      <({String method, String url, String? auth, Object? body})>[];

  Future<void> reply(HttpRequest request, int status, [Object? body]) async {
    request.response.statusCode = status;
    if (body != null) {
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(body));
    }
    await request.response.close();
  }

  Future<void> Function(HttpRequest) refusal(int status, String code) =>
      (request) =>
          reply(request, status, {'code': code, 'message': 'Synthetic'});

  Future<void> signIn(String userId) => client.auth.recoverSession(
    jsonEncode({
      'access_token': 'synthetic',
      'token_type': 'bearer',
      'user': {'id': userId},
    }),
  );

  setUp(() async {
    requests.clear();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final body = await utf8.decodeStream(request);
      requests.add((
        method: request.method,
        url: request.uri.toString(),
        auth: request.headers.value(HttpHeaders.authorizationHeader),
        body: body.isEmpty ? null : jsonDecode(body),
      ));
      final ending = request.uri.path.endsWith('/can_end_consultation_request');
      await (ending ? canEnd : answer)(request);
    });
    canEnd = (request) => reply(request, 200, true);
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    await signIn('u1');
    repository = SupabasePhoneSharingRepository(client);
  });

  test('reads the sharing of one request', () async {
    answer = (request) => reply(request, 200, [_row]);

    final sharing = (await repository.load('u1', 'r1'))!;

    expect(
      {
        for (final request in requests)
          (request.method, request.url, request.auth),
      },
      {
        for (final function in const [
          'get_my_phone_sharing',
          'can_end_consultation_request',
        ])
          ('GET', '/rest/v1/rpc/$function?p_request_id=r1', 'Bearer synthetic'),
      },
    );
    expect(sharing.canEnd, isTrue);
    expect(sharing.canShare, isTrue);
    expect(sharing.hasPhone, isTrue);
    expect(sharing.sharesPhone, isFalse);
    expect(sharing.otherPhone, '+000000321');
    // An object that lands in an error text must not carry the number along.
    expect('$sharing', isNot(contains('321')));
  });

  test('a number that is not shared stays null', () async {
    answer = (request) => reply(request, 200, [
      {..._row, 'other_phone': null},
    ]);

    expect((await repository.load('u1', 'r1'))!.otherPhone, isNull);
  });

  test('a server without the function has no sharing yet', () async {
    answer = refusal(404, 'PGRST202');

    expect(await repository.load('u1', 'r1'), isNull);
  });

  test('a server that cannot end a request still shares', () async {
    answer = (request) => reply(request, 200, [_row]);
    canEnd = refusal(404, 'PGRST202');

    expect((await repository.load('u1', 'r1'))!.canEnd, isFalse);

    canEnd = refusal(502, 'GATEWAY');
    await expectLater(
      repository.load('u1', 'r1'),
      throwsA(isA<PostgrestException>()),
    );
    canEnd = (request) => reply(request, 200, 'yes');
    await expectLater(repository.load('u1', 'r1'), throwsFormatException);
  });

  test('ending a request is one call', () async {
    answer = (request) => reply(request, 200, '2099-01-01T00:00:00Z');
    await repository.end('u1', 'r1');

    expect(requests.single.method, 'POST');
    expect(requests.single.url, '/rest/v1/rpc/end_consultation_request');
    expect(requests.single.body, {'p_request_id': 'r1'});
    expect(requests.single.auth, 'Bearer synthetic');
  });

  test('every other problem stays an error', () async {
    for (final (status, code) in const [
      (403, '42501'),
      (404, 'PGRST205'),
      (502, 'GATEWAY'),
    ]) {
      answer = refusal(status, code);
      await expectLater(
        repository.load('u1', 'r1'),
        throwsA(isA<PostgrestException>()),
        reason: code,
      );
    }
    for (final rows in [
      const <Object>[],
      const [_row, _row],
      [
        {..._row, 'shares_phone': null},
      ],
      [
        {..._row, 'other_phone': 321},
      ],
    ]) {
      answer = (request) => reply(request, 200, rows);
      await expectLater(
        repository.load('u1', 'r1'),
        throwsFormatException,
        reason: '$rows',
      );
    }
  });

  test('each switch calls its own function, once', () async {
    answer = (request) => reply(request, 204);
    await repository.setSharing('u1', 'r1', share: true);
    answer = (request) => reply(request, 200, '2099-01-01T00:00:00Z');
    await repository.setSharing('u1', 'r1', share: false);

    expect(
      [for (final request in requests) (request.method, request.url)],
      [
        ('POST', '/rest/v1/rpc/start_my_phone_sharing'),
        ('POST', '/rest/v1/rpc/withdraw_my_phone_sharing'),
      ],
    );
    expect(requests.first.body, {'p_request_id': 'r1'});
    expect(requests.last.body, {'p_request_id': 'r1'});
    expect(requests.last.auth, 'Bearer synthetic');
  });

  test('a switch that is not answered or refused is an error', () async {
    for (final (status, code) in const [(400, '55000'), (502, 'GATEWAY')]) {
      answer = refusal(status, code);
      requests.clear();
      await expectLater(
        repository.setSharing('u1', 'r1', share: true),
        throwsA(isA<PostgrestException>()),
        reason: code,
      );
      expect(requests, hasLength(1), reason: code);
    }
  });

  test('nothing is sent for someone who is not signed in', () async {
    answer = (request) => reply(request, 200, [_row]);

    await expectLater(repository.load('u2', 'r1'), throwsStateError);
    await expectLater(
      repository.setSharing('u2', 'r1', share: true),
      throwsStateError,
    );
    expect(requests, isEmpty);
  });

  test('an answer that arrives after signing out is dropped', () async {
    answer = (request) async {
      await signIn('u2');
      await reply(request, 200, [_row]);
    };

    await expectLater(repository.load('u1', 'r1'), throwsStateError);
  });
}
