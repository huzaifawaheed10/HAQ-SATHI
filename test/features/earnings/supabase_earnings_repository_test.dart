import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/cases/domain/case_fee.dart';
import 'package:haqsathi/features/earnings/data/earnings_repository.dart';
import 'package:haqsathi/features/earnings/domain/earnings.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef _Sent = ({
  String method,
  String path,
  Map<String, String> query,
  String? auth,
  String body,
});

const _casesPath = '/rest/v1/rpc/get_my_cases';
const _sharesPath = '/rest/v1/case_shares';

Map<String, Object?> _row(
  String id, {
  int fee = 500000,
  String payment = 'unpaid',
  String? paidAt,
  String createdAt = '2026-12-10T10:00:00+00:00',
}) => {
  'case_id': id,
  'title': 'Title $id',
  'client_name': 'Client $id',
  'case_type': 'criminal',
  'fee_amount_paisa': fee,
  'payment_status': payment,
  'paid_at': paidAt,
  'created_at': createdAt,
};

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseEarningsRepository repository;
  late List<_Sent> sent;
  late Map<String, Future<void> Function(HttpRequest request)> answers;

  /// 23 December 2026 in Pakistan.
  DateTime now() => DateTime.utc(2026, 12, 23, 12);

  Future<void> reply(
    HttpRequest request,
    int status,
    Object? body, {
    ContentType? type,
  }) async {
    request.response.statusCode = status;
    request.response.headers.contentType = type ?? ContentType.json;
    request.response.write(type == null ? jsonEncode(body) : body);
    await request.response.close();
  }

  Future<void> Function(HttpRequest) json(Object? body) =>
      (request) => reply(request, 200, body);

  Future<void> badGateway(HttpRequest request) =>
      reply(request, 502, '<html>Bad gateway</html>', type: ContentType.html);

  Future<void> signIn(SupabaseClient client, String userId) =>
      client.auth.recoverSession(
        jsonEncode({
          'access_token': 'synthetic',
          'token_type': 'bearer',
          'user': {'id': userId},
        }),
      );

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    sent = [];
    answers = {_sharesPath: json(const <Object>[])};
    server.listen((request) async {
      sent.add((
        method: request.method,
        path: request.uri.path,
        query: request.uri.queryParameters,
        auth: request.headers.value(HttpHeaders.authorizationHeader),
        body: await utf8.decoder.bind(request).join(),
      ));
      final answer = answers[request.uri.path];
      await (answer ?? (r) => reply(r, 404, {'code': 'TEST'}))(request);
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    await signIn(client, 'owner');
    repository = SupabaseEarningsRepository(client, now: now);
  });

  group('summary', () {
    Future<EarningsSummary> read([
      EarningsPeriod period = EarningsPeriod.allTime,
    ]) => repository.summary('owner', period);

    test('lists the fee of every case and marks the shared ones', () async {
      answers[_casesPath] = json([
        _row('a'),
        _row('b', payment: 'paid', paidAt: '2026-12-20T10:00:00+00:00'),
        _row('c', fee: 0, payment: 'free'),
      ]);
      answers[_sharesPath] = json([
        {'case_id': 'b'},
      ]);

      final entries = (await read()).entries;

      expect(
        [for (final e in entries) (e.caseId, e.title, e.clientName)],
        [
          ('a', 'Title a', 'Client a'),
          ('b', 'Title b', 'Client b'),
          ('c', 'Title c', 'Client c'),
        ],
      );
      expect([for (final e in entries) e.amountPaisa], [500000, 500000, 0]);
      expect(
        [for (final e in entries) e.status],
        [FeeStatus.unpaid, FeeStatus.paid, FeeStatus.free],
      );
      expect([for (final e in entries) e.shared], [false, true, false]);
      expect(sent.first.query, {
        'select': 'case_id,title,client_name,case_type,fee_amount_paisa,payment_status,paid_at,created_at',
      });
      expect(sent.last.query, {
        'select': 'case_id',
        'lawyer_user_id': 'eq.owner',
      });
      expect({for (final s in sent) s.auth}, {'Bearer synthetic'});
    });

    test('this month counts payments by the day they were received', () async {
      answers[_casesPath] = json([
        // Midnight in Pakistan is 19:00 UTC on the day before.
        _row('first', payment: 'paid', paidAt: '2026-11-30T19:00:00+00:00'),
        _row('late', payment: 'paid', paidAt: '2026-11-30T18:59:59+00:00'),
        _row(
          'old case, paid now',
          payment: 'paid',
          paidAt: '2026-12-31T18:59:59+00:00',
          createdAt: '2026-01-05T10:00:00+00:00',
        ),
        _row('next', payment: 'paid', paidAt: '2026-12-31T19:00:00+00:00'),
        _row('last year', payment: 'paid', paidAt: '2025-12-15T10:00:00+00:00'),
      ]);

      final month = await read(EarningsPeriod.thisMonth);

      expect(
        [for (final e in month.entries) e.caseId],
        ['first', 'old case, paid now'],
      );
      expect((await read()).entries, hasLength(5));
    });

    test(
      'this month counts other fees by the day the case was added',
      () async {
        answers[_casesPath] = json([
          _row('new unpaid', createdAt: '2026-11-30T19:00:00+00:00'),
          _row('old unpaid', createdAt: '2026-11-30T18:59:59+00:00'),
          _row('new free', fee: 0, payment: 'free'),
        ]);

        final month = await read(EarningsPeriod.thisMonth);

        expect(
          [for (final e in month.entries) e.caseId],
          ['new unpaid', 'new free'],
        );
      },
    );

    test('no cases needs no second read', () async {
      answers[_casesPath] = json(const <Object>[]);

      expect((await read()).entries, isEmpty);
      expect(sent, hasLength(1));
    });

    test('fails instead of leaving a fee out', () async {
      for (final bad in [
        {..._row('x'), 'payment_status': 'refunded'},
        {..._row('x'), 'fee_amount_paisa': null},
        {..._row('x'), 'created_at': 'soon'},
        _row('x', payment: 'paid'),
      ]) {
        answers[_casesPath] = json([_row('a'), bad]);

        await expectLater(read(), throwsA(anything), reason: '$bad');
      }
      answers[_casesPath] = json([_row('a')]);
      answers[_sharesPath] = badGateway;
      await expectLater(read(), throwsA(anything));
      answers[_casesPath] = badGateway;
      await expectLater(read(), throwsA(anything));
    });
  });

  test(
    'an answer for another account is dropped, and none is asked for',
    () async {
      // The account changes while the last of the two reads is answered.
      answers[_casesPath] = json([_row('a')]);
      answers[_sharesPath] = (request) async {
        await signIn(client, 'someone-else');
        await reply(request, 200, const <Object>[]);
      };
      await expectLater(
        repository.summary('owner', EarningsPeriod.allTime),
        throwsA(anything),
      );
      expect(sent, hasLength(2));

      await expectLater(
        repository.summary('owner', EarningsPeriod.allTime),
        throwsA(anything),
      );
      expect(sent, hasLength(2));
    },
  );
}
