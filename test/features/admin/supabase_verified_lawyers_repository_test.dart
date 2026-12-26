import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/supabase_verified_lawyers_repository.dart';
import 'package:haqsathi/features/admin/domain/verified_lawyer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseVerifiedLawyersRepository repository;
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
    repository = SupabaseVerifiedLawyersRepository(client);
  });

  const row = {
    'lawyer_user_id': 'l1',
    'display_name': null,
    'city': null,
    'submitted_license': '2018-1123',
    'verified_license': '2018-1123',
  };

  test('is asked for the verified ones only', () async {
    answer = (200, [row]);
    final lawyers = await repository.verified('admin');

    expect(
      sent.single.$2,
      '/rest/v1/rpc/admin_get_lawyer_applications?p_status=verified',
    );
    expect(lawyers.single.name, isNull);
    expect(lawyers.single.city, isNull);
    expect(lawyers.single.license, '2018-1123');

    answer = (
      200,
      [
        {...row, 'verified_license': null},
      ],
    );
    await expectLater(repository.verified('admin'), throwsFormatException);
  });

  Future<void> suspend() =>
      repository.suspend('admin', 'l1', reason: '  Synthetic reason ');
  Matcher failsWith(SuspendProblem problem) => throwsA(
    isA<SuspendFailure>().having((f) => f.problem, 'problem', problem),
  );

  test('sends the lawyer and the trimmed reason once', () async {
    answer = (204, null);
    await suspend();

    expect(sent.single.$1, 'POST');
    expect(sent.single.$2, '/rest/v1/rpc/admin_suspend_lawyer');
    expect(sent.single.$3, {
      'p_lawyer_user_id': 'l1',
      'p_reason': 'Synthetic reason',
    });
  });

  test('a refusal changed nothing, another error is unconfirmed', () async {
    answer = (400, {'code': '55000', 'message': 'not eligible'});
    await expectLater(suspend(), failsWith(SuspendProblem.notDone));

    answer = (500, {'message': 'gone'});
    await expectLater(suspend(), failsWith(SuspendProblem.unconfirmed));
  });

  test('nothing is sent for another account', () async {
    await expectLater(
      repository.suspend('other', 'l1', reason: 'Synthetic'),
      failsWith(SuspendProblem.notDone),
    );
    expect(sent, isEmpty);
  });
}
