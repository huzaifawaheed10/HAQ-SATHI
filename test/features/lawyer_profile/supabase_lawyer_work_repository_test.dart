import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/cases/domain/case_fee.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<LawyerWorkRepository> _repository(
  (int, Object?) Function(String path) answer,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((request) async {
    final (status, body) = answer(request.uri.path);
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
  return LawyerWorkRepository(client);
}

(int, Object?) _requests(String path, (int, Object?) names) => switch (path) {
  '/rest/v1/consultation_requests' => (
    200,
    [
      {'id': 'r1', 'purpose': 'legal_issue', 'status': 'sent'},
      {'id': 'r2', 'purpose': 'legal_issue', 'status': 'declined'},
    ],
  ),
  '/rest/v1/rpc/get_my_request_citizens' => names,
  _ => (200, const <Object>[]),
};

void main() {
  test('a request carries the name and city the server gives', () async {
    final repository = await _repository(
      (path) => _requests(path, (
        200,
        [
          {
            'request_id': 'r1',
            'display_name': 'Synthetic Person',
            'city': 'Peshawar',
          },
        ],
      )),
    );
    final items = await repository.load('owner', cases: false);

    expect(items.first.citizenName, 'Synthetic Person');
    expect(items.first.citizenCity, 'Peshawar');
    expect(items.last.citizenName, isNull);
  });

  test('requests still load from a server without the names', () async {
    final repository = await _repository(
      (path) => _requests(path, (
        404,
        {'code': 'PGRST202', 'message': 'No function'},
      )),
    );
    final items = await repository.load('owner', cases: false);

    expect(items, hasLength(2));
    expect(items.first.citizenName, isNull);
  });

  test('a case keeps the fee and the hearing the server sends', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode(
          request.uri.path == '/rest/v1/rpc/get_my_cases'
              ? [
                  {
                    'case_id': 'case-1',
                    'title': 'Synthetic case',
                    'client_name': 'Synthetic client',
                    'court': 'Synthetic court',
                    'stage': 'hearing',
                    'hearing_at': '2026-12-28T05:00:00+00:00',
                    'fee_amount_paisa': 500000,
                    'payment_status': 'unpaid',
                    'reminder_minutes': 1440,
                  },
                  for (final id in ['case-2', 'case-3'])
                    {
                      'case_id': id,
                      'title': 'Synthetic $id',
                      'stage': 'filed',
                      'fee_amount_paisa': 0,
                      'payment_status': 'free',
                    },
                ]
              : request.uri.path == '/rest/v1/case_voice_notes'
              ? const [
                  {
                    'case_id': 'case-2',
                    'object_path': 'owner/case-2/a.m4a',
                    'seconds': 24,
                  },
                ]
              : request.uri.path != '/rest/v1/case_shares'
              ? const <Object>[]
              : const [
                  {'case_id': 'case-2', 'withdrawn_at': null},
                  {
                    'case_id': 'case-3',
                    'withdrawn_at': '2026-12-24T05:00:00+00:00',
                  },
                ],
        ),
      );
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

    final items = await LawyerWorkRepository(client).load('owner', cases: true);

    final item = items.first;
    expect(item.feePaisa, 500000);
    expect(item.feeStatus, FeeStatus.unpaid);
    expect(item.hearingAt, DateTime.utc(2026, 12, 28, 5));
    expect(item.reminderMinutes, 1440);
    expect(
      [for (final item in items) item.sharing],
      [CaseSharing.private, CaseSharing.shared, CaseSharing.stopped],
    );
    expect(
      [for (final item in items) item.voiceNote?.length],
      [null, '0:24', null],
    );
  });
}
