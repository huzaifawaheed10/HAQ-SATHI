import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/notices/data/supabase_notices_repository.dart';
import 'package:haqsathi/features/notices/domain/notice.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseNoticesRepository repository;
  Object? answer;
  final requests = <String>[];

  setUp(() async {
    requests.clear();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final body = await utf8.decodeStream(request);
      requests.add('${request.method} ${request.uri} $body'.trim());
      request.response.headers.contentType = ContentType.json;
      if (answer == null) {
        request.response.statusCode = 204;
      } else {
        request.response.write(jsonEncode(answer));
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
        'user': {'id': 'c1'},
      }),
    );
    repository = SupabaseNoticesRepository(client);
  });

  test(
    'loads the newest notices of this account, also of a new kind',
    () async {
      answer = [
        {
          'id': 'n2',
          'kind': 'case_shared',
          'created_at': '2026-12-25T01:00:00+00:00',
          'read_at': null,
        },
        {
          'id': 'n1',
          'kind': 'something_later',
          'created_at': '2026-12-24T01:00:00+00:00',
          'read_at': '2026-12-24T02:00:00+00:00',
        },
      ];
      final notices = await repository.load('c1');

      expect(requests, [
        'GET /rest/v1/notifications?select=id%2Ckind%2Ccreated_at%2Cread_at'
            '&recipient_id=eq.c1&order=created_at.desc.nullslast&limit=50',
      ]);
      expect(
        [for (final n in notices) (n.id, n.kind, n.isNew)],
        [('n2', NoticeKind.caseShared, true), ('n1', null, false)],
      );
      expect(notices.first.at, DateTime.utc(2026, 12, 25, 1));
    },
  );

  test('knows every kind the server writes', () {
    final migrations = [
      for (final file in Directory('supabase/migrations').listSync())
        if (file is File) file.readAsStringSync(),
    ].join('\n');
    final written = RegExp(
      r'create type public\.notification_kind as enum \(([^)]*)\)',
    ).firstMatch(migrations)![1]!;
    final kinds = [
      for (final name in RegExp("'([a-z_]+)'").allMatches(written)) name[1]!,
      for (final added in RegExp(
        r"alter type public\.notification_kind add value '([a-z_]+)'",
      ).allMatches(migrations))
        added[1]!,
    ];
    expect(kinds, hasLength(NoticeKind.values.length));
    expect(kinds.map(NoticeKind.parse), unorderedEquals(NoticeKind.values));
  });

  test('marks only what was shown, by the clock of the server', () async {
    answer = null;
    await repository.markRead('c1', const []);
    expect(requests, isEmpty);

    await repository.markRead('c1', ['n1', 'n2']);
    expect(requests, [
      'PATCH /rest/v1/notifications?recipient_id=eq.c1'
          '&id=in.%28%22n1%22%2C%22n2%22%29&read_at=is.null {"read_at":"now"}',
    ]);
  });

  test('another account is refused before anything is asked', () async {
    await expectLater(repository.load('c2'), throwsStateError);
    await expectLater(repository.markRead('c2', ['n1']), throwsStateError);
    expect(requests, isEmpty);
  });
}
