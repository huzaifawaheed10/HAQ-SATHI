import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/contacts/domain/contact_state.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/safety/data/safety_repository.dart';
import 'package:haqsathi/features/safety/domain/safety.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Answers each table and function with its rows, or refuses with a code.
Future<({SupabaseClient client, List<String> asked})> _server(
  Map<String, Object> answers,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  final asked = <String>[];
  server.listen((request) async {
    final name = request.uri.pathSegments.last;
    asked.add(name);
    final answer = answers[name] ?? const [];
    request.response.headers.contentType = ContentType.json;
    if (answer is String) {
      request.response.statusCode = HttpStatus.badRequest;
      request.response.write(
        jsonEncode({'code': answer, 'message': 'Synthetic refusal'}),
      );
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
      'user': {'id': 'u1'},
    }),
  );
  return (client: client, asked: asked);
}

const _function = 'get_my_unavailable_contacts';
const _gone = [
  {'request_id': 'r1', 'case_id': null, 'can_end': true},
  {'request_id': 'r2', 'case_id': null, 'can_end': false},
  {'request_id': null, 'case_id': 'k1', 'can_end': true},
];

Map<String, Object?> _request(String id, String status) => {
  'id': id,
  'lawyer_id': 'l1',
  'description': 'Synthetic request',
  'status': status,
  'purpose': 'consultation',
  'created_at': '2026-01-02T09:00:00Z',
};

const _share = {
  'lawyer_user_id': 'l1',
  'title': 'Synthetic case',
  'court': 'Synthetic Court',
  'stage': 'filed',
};

const _case = {
  'title': 'Synthetic case',
  'court': 'Synthetic Court',
  'stage': 'filed',
  'client_name': 'Synthetic Client',
  'fee_amount_paisa': 0,
  'payment_status': 'free',
};

void main() {
  test('a citizen learns whose lawyer is gone', () async {
    final server = await _server({
      'consultation_requests': [
        _request('r1', 'accepted'),
        _request('r2', 'accepted'),
        _request('r3', 'accepted'),
      ],
      'case_shares': [
        {..._share, 'case_id': 'k1'},
        {..._share, 'case_id': 'k2'},
      ],
      _function: _gone,
    });
    final history = await CitizenHistoryRepository(server.client).load('u1');

    expect(
      [for (final request in history.requests) request.contact],
      [ContactState.goneCanEnd, ContactState.gone, ContactState.active],
    );
    expect(
      [for (final shared in history.cases) shared.contact],
      [ContactState.goneCanEnd, ContactState.active],
    );
  });

  test('a lawyer learns which person is gone', () async {
    final server = await _server({
      'consultation_requests': [
        _request('r1', 'accepted'),
        _request('r3', 'accepted'),
      ],
      'get_my_cases': [
        {..._case, 'case_id': 'k1'},
        {..._case, 'case_id': 'k2'},
      ],
      _function: _gone,
    });
    final repository = LawyerWorkRepository(server.client);

    expect(
      [
        for (final item in await repository.load('u1', cases: false))
          item.contact,
      ],
      [ContactState.goneCanEnd, ContactState.active],
    );
    expect(
      [
        for (final item in await repository.load('u1', cases: true))
          item.contact,
      ],
      [ContactState.goneCanEnd, ContactState.active],
    );
  });

  test('nobody is gone on a server that cannot say', () async {
    final server = await _server({
      'consultation_requests': [_request('r1', 'accepted')],
      'get_my_cases': [
        {..._case, 'case_id': 'k1'},
      ],
      _function: 'PGRST202',
    });
    final history = await CitizenHistoryRepository(server.client).load('u1');
    expect(history.requests.single.contact, ContactState.active);
    final work = LawyerWorkRepository(server.client);
    expect(
      (await work.load('u1', cases: false)).single.contact,
      ContactState.active,
    );
    expect(
      (await work.load('u1', cases: true)).single.contact,
      ContactState.active,
    );
    expect(server.asked.where((name) => name == _function), hasLength(3));
  });

  test(
    'the server is not asked without an accepted request or a case',
    () async {
      final server = await _server({
        'consultation_requests': [
          _request('r1', 'sent'),
          _request('r2', 'cancelled'),
        ],
      });
      await CitizenHistoryRepository(server.client).load('u1');
      final work = LawyerWorkRepository(server.client);
      await work.load('u1', cases: false);
      await work.load('u1', cases: true);
      expect(server.asked, isNot(contains(_function)));
    },
  );

  test('a block that finds nobody is told from one that is refused', () async {
    for (final (code, problem) in [
      ('42501', SafetyProblem.nobodyThere),
      ('PGRST301', SafetyProblem.refused),
    ]) {
      final server = await _server({'block_person': code});
      await expectLater(
        SupabaseSafetyRepository(server.client)
            .block('u1', const RequestTarget('r1')),
        throwsA(
          isA<SafetyFailure>().having((e) => e.problem, 'problem', problem),
        ),
      );
    }
  });
}
