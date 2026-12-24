import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_overview_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_overview.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _row = <String, Object?>{
  'open_reports': 2,
  'verified_lawyers': 3,
  'verified_lawyers_by_city': [
    {'city': 'Peshawar', 'lawyers': 2},
    {'city': null, 'lawyers': 1},
  ],
  'questions_asked': 318,
  'questions_this_week': 47,
  'requests_by_status': {
    'sent': 24,
    'accepted': 61,
    'declined': 9,
    'cancelled': 0,
  },
};

void main() {
  late SupabaseClient client;
  late SupabaseAdminOverviewRepository repository;
  late Future<void> Function(HttpRequest request) answer;
  final requests = <(String method, String path, String? auth)>[];

  Future<void> reply(HttpRequest request, int status, Object? body) async {
    request.response.statusCode = status;
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(body));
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
    server.listen((request) {
      requests.add((
        request.method,
        request.uri.toString(),
        request.headers.value(HttpHeaders.authorizationHeader),
      ));
      answer(request);
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    await signIn('admin');
    repository = SupabaseAdminOverviewRepository(client);
  });

  test('reads the six figures in one call', () async {
    answer = (request) => reply(request, 200, [_row]);

    final counts = (await repository.counts('admin'))!;

    expect(requests, [
      ('GET', '/rest/v1/rpc/admin_get_overview_counts', 'Bearer synthetic'),
    ]);
    expect(counts.openReports, 2);
    expect(counts.verifiedLawyers, 3);
    expect(counts.lawyersByCity, [
      (city: 'Peshawar', lawyers: 2),
      (city: null, lawyers: 1),
    ]);
    expect(counts.requestsByStatus, {
      RequestStatus.sent: 24,
      RequestStatus.accepted: 61,
      RequestStatus.declined: 9,
      RequestStatus.cancelled: 0,
    });
  });

  test('reads how often articles were opened', () async {
    answer = (request) => reply(request, 200, [
      {'article_no': '10A', 'openings': 7},
    ]);
    expect(await repository.articleOpenings('admin'), [
      (article: '10A', openings: 7),
    ]);
    expect(requests, [
      ('GET', '/rest/v1/rpc/admin_get_article_openings', 'Bearer synthetic'),
    ]);

    answer = (request) => reply(request, 200, const <Object>[]);
    expect(await repository.articleOpenings('admin'), isEmpty);
    for (final rows in const [
      {'article_no': '10'},
      [
        {'article_no': '10', 'openings': null},
      ],
    ]) {
      answer = (request) => reply(request, 200, rows);
      await expectLater(
        repository.articleOpenings('admin'),
        throwsFormatException,
      );
    }
  });

  test('a server without the function has no figures yet', () async {
    answer = refusal(404, 'PGRST202');

    expect(await repository.counts('admin'), isNull);
    expect(await repository.articleOpenings('admin'), isNull);
  });

  test('every other problem stays an error', () async {
    for (final (status, code) in const [
      (403, '42501'), // not an administrator
      (404, 'PGRST205'),
      (502, 'GATEWAY'),
    ]) {
      answer = refusal(status, code);
      await expectLater(
        repository.counts('admin'),
        throwsA(isA<PostgrestException>()),
        reason: code,
      );
    }
    for (final rows in [
      const <Object>[],
      [
        {..._row, 'open_reports': null},
      ],
      [
        {..._row, 'verified_lawyers_by_city': 'Peshawar'},
      ],
      [
        {
          ..._row,
          'requests_by_status': {'sent': 24},
        },
      ],
    ]) {
      answer = (request) => reply(request, 200, rows);
      await expectLater(
        repository.counts('admin'),
        throwsA(isA<FormatException>()),
        reason: '$rows',
      );
    }
  });

  test('only the signed-in administrator gets an answer', () async {
    answer = (request) async {
      await signIn('someone-else');
      await reply(request, 200, [_row]);
    };
    await expectLater(repository.counts('admin'), throwsStateError);
    expect(requests, hasLength(1));

    await expectLater(repository.counts('admin'), throwsStateError);
    expect(requests, hasLength(1));
  });
}
