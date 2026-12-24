import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/supabase_suspended_lawyers_repository.dart';
import 'package:haqsathi/features/admin/domain/suspended_lawyer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseSuspendedLawyersRepository repository;
  late (int status, Object? body) answer;
  final sent = <(String method, String url, Object? body)>[];

  setUp(() async {
    sent.clear();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final body = await utf8.decodeStream(request);
      sent.add((
        request.method,
        '${request.uri}',
        body.isEmpty ? null : jsonDecode(body),
      ));
      request.response.statusCode = answer.$1;
      request.response.headers.contentType = ContentType.json;
      if (answer.$1 != 204) request.response.write(jsonEncode(answer.$2));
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
        'user': {'id': 'admin'},
      }),
    );
    repository = SupabaseSuspendedLawyersRepository(client);
  });

  const row = {
    'lawyer_user_id': 'l1',
    'display_name': null,
    'submitted_license': '2018-1123',
    'verified_license': '2018-1123',
    'suspension_reason': 'Synthetic reason',
  };

  test('is asked for the suspended ones only', () async {
    answer = (200, [row]);
    final lawyers = await repository.suspended('admin');

    expect(
      sent.single.$2,
      '/rest/v1/rpc/admin_get_lawyer_applications?p_status=suspended',
    );
    expect(lawyers.single.name, isNull);
    expect(lawyers.single.license, '2018-1123');
    expect(lawyers.single.reason, 'Synthetic reason');

    answer = (
      200,
      [
        {...row, 'suspension_reason': null},
      ],
    );
    await expectLater(repository.suspended('admin'), throwsFormatException);
  });

  Future<void> reinstate({bool listed = false}) => repository.reinstate(
    'admin',
    'l1',
    reason: ' Synthetic ',
    listed: listed,
  );
  Matcher fails(ReinstateProblem problem) => throwsA(
    isA<ReinstateFailure>().having((f) => f.problem, 'problem', problem),
  );

  test('gets the reason and the choice in the body', () async {
    answer = (204, null);
    await reinstate(listed: true);
    expect(sent.single.$1, 'POST');
    expect(sent.single.$2, '/rest/v1/rpc/admin_reinstate_lawyer');
    expect(sent.single.$3, {
      'p_lawyer_user_id': 'l1',
      'p_reason': 'Synthetic',
      'p_list_after_reinstatement': true,
    });
  });

  test('its refusals and its silence are told apart', () async {
    answer = (
      403,
      {
        'code': '42501',
        'message': 'Lawyer must accept current consent before relisting',
      },
    );
    await expectLater(
      reinstate(listed: true),
      fails(ReinstateProblem.cannotBeListed),
    );
    answer = (403, {'code': '42501', 'message': 'Administrator required'});
    await expectLater(reinstate(listed: true), fails(ReinstateProblem.notDone));
    answer = (502, {'code': 'GATEWAY', 'message': 'x'});
    await expectLater(reinstate(), fails(ReinstateProblem.unconfirmed));
    await expectLater(
      repository.reinstate('other', 'l1', reason: 'x', listed: false),
      fails(ReinstateProblem.notDone),
    );
  });
}
