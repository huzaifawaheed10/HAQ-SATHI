import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/report_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseReportRepository repository;
  late (int status, Object? body) answer;
  final urls = <String>[];

  setUp(() async {
    urls.clear();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      urls.add('${request.method} ${request.uri}');
      await request.drain<void>();
      request.response
        ..statusCode = answer.$1
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(answer.$2));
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
    repository = SupabaseReportRepository(client);
  });

  test('counts the reports of this citizen about this lawyer', () async {
    answer = (
      200,
      [
        {'id': 'p1'},
        {'id': 'p2'},
      ],
    );
    expect(await repository.count('c1', 'l1'), 2);
    expect(
      urls.single,
      'GET /rest/v1/reports?select=id&reporter_id=eq.c1&lawyer_id=eq.l1',
    );
  });

  test('asks whether the admin still has a report open', () async {
    answer = (
      200,
      [
        {'id': 'p1'},
      ],
    );
    expect(await repository.hasOpen('c1', 'l1'), isTrue);
    expect(
      urls.single,
      'GET /rest/v1/reports?select=id&reporter_id=eq.c1&lawyer_id=eq.l1'
      '&status=eq.open&limit=1',
    );
    answer = (200, <Object>[]);
    expect(await repository.hasOpen('c1', 'l1'), isFalse);
  });

  test('a refusal says that nothing was sent', () async {
    answer = (403, {'code': '42501', 'message': 'Synthetic'});
    await expectLater(
      repository.submit('c1', 'l1', 'Other', null),
      throwsA(
        isA<ReportRefused>().having((e) => e.notAllowed, 'notAllowed', isTrue),
      ),
    );
    answer = (400, {'code': '23514', 'message': 'Synthetic'});
    await expectLater(
      repository.submit('c1', 'l1', 'Other', null),
      throwsA(
        isA<ReportRefused>().having((e) => e.notAllowed, 'notAllowed', isFalse),
      ),
    );
  });

  test('a fault on the way leaves the outcome open', () async {
    answer = (502, {'message': 'Synthetic'});
    await expectLater(
      repository.submit('c1', 'l1', 'Other', null),
      throwsA(isNot(isA<ReportRefused>())),
    );
  });
}
