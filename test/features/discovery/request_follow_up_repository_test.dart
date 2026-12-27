import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/request_follow_up_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Answers each path with what [answer] returns: the status and the body.
Future<(SupabaseRequestFollowUpRepository, List<String>)> _repository(
  (int, Object?) Function(String path, String query) answer,
) async {
  final asked = <String>[];
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((request) async {
    asked.add(request.uri.path);
    final (status, body) = answer(request.uri.path, request.uri.query);
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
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
      'user': {'id': 'owner'},
    }),
  );
  return (SupabaseRequestFollowUpRepository(client), asked);
}

const _missing = (404, {'code': 'PGRST202', 'message': 'No function'});

void main() {
  const requests = '/rest/v1/consultation_requests';
  const canEnd = '/rest/v1/rpc/can_end_consultation_request';
  const cancel = '/rest/v1/rpc/cancel_consultation_request';

  test('a request without an answer is open', () async {
    final (repository, asked) = await _repository(
      (path, _) => (
        200,
        [
          {'id': 'r1', 'status': 'sent'},
        ],
      ),
    );
    expect(await repository.hasOpenRequest('owner', 'l1'), isTrue);
    expect(asked, [requests]);
  });

  for (final noCase in [true, false]) {
    test('an accepted request is open only without a case: $noCase', () async {
      final (repository, _) = await _repository(
        (path, _) => path == canEnd
            ? (200, noCase)
            : (
                200,
                [
                  {'id': 'r1', 'status': 'accepted'},
                ],
              ),
      );
      expect(await repository.hasOpenRequest('owner', 'l1'), noCase);
    });
  }

  test('on a server that cannot tell, an accepted request is not', () async {
    final (repository, _) = await _repository(
      (path, _) => path == canEnd
          ? _missing
          : (
              200,
              [
                {'id': 'r1', 'status': 'accepted'},
              ],
            ),
    );
    expect(await repository.hasOpenRequest('owner', 'l1'), isFalse);
  });

  test('cancels on the server', () async {
    final (repository, asked) = await _repository(
      (_, _) => (200, '2026-12-28T05:00:00+00:00'),
    );
    await repository.cancel('owner', 'r1');
    expect(asked, [cancel]);
  });

  test('a server without cancelling says so', () async {
    final (repository, _) = await _repository((_, _) => _missing);
    await expectLater(
      repository.cancel('owner', 'r1'),
      throwsA(isA<RequestCancelUnavailable>()),
    );
  });
}
