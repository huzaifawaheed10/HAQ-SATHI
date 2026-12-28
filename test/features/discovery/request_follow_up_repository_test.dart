import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/request_follow_up_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Answers each path with what [answer] returns: the status and the body.
Future<(SupabaseRequestFollowUpRepository, List<String>)> _repository(
  (int, Object?) Function(String path, String query) answer, {
  void Function(Object? body)? onBody,
}) async {
  final asked = <String>[];
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((request) async {
    asked.add(request.uri.path);
    if (request.method == 'POST') {
      onBody?.call(jsonDecode(await utf8.decodeStream(request)));
    }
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

  group('a rating', () {
    const rate = '/rest/v1/rpc/rate_lawyer';

    test('goes to the server with the request it is about', () async {
      Object? sent;
      final (repository, asked) = await _repository(
        (_, _) => (204, null),
        onBody: (body) => sent = body,
      );
      await repository.rate('owner', 'r1', 4);
      expect(asked, [rate]);
      expect(sent, {'p_request_id': 'r1', 'p_stars': 4});
    });

    for (final (code, status, problem) in [
      ('PT409', 409, RatingProblem.alreadyRated),
      ('42501', 403, RatingProblem.refused),
      ('XX', 502, RatingProblem.unconfirmed),
    ]) {
      test('$code is ${problem.name}', () async {
        final (repository, _) = await _repository(
          (_, _) => (status, {'code': code, 'message': 'no'}),
        );
        await expectLater(
          repository.rate('owner', 'r1', 4),
          throwsA(
            isA<RatingFailure>().having((e) => e.problem, 'problem', problem),
          ),
        );
      });
    }
  });
}
