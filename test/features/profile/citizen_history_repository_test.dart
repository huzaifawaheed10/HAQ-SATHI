import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('a sent request has its id and the name of its lawyer', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final selected = <String, String?>{};
    server.listen((request) async {
      final table = request.uri.pathSegments.last;
      selected[table] = request.uri.queryParameters['select'];
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode([
          if (table == 'consultation_requests')
            {
              'id': 'r1',
              'lawyer_id': 'l1',
              'description': 'Synthetic request',
              'status': 'accepted',
              'purpose': 'consultation',
              'created_at': '2099-01-02T09:00:00Z',
              'accepted_at': '2099-01-03T09:00:00Z',
            },
          if (table == 'case_shares')
            {
              'case_id': 'k1',
              'lawyer_user_id': 'l2',
              'title': 'Synthetic case',
              'court': 'Synthetic Court',
              'stage': 'filed',
            },
          if (table == 'case_voice_notes')
            {'case_id': 'k1', 'object_path': 'l2/k1/a.m4a', 'seconds': 64},
          if (table == 'lawyer_public_profiles')
            {'user_id': 'l1', 'display_name': ' Synthetic Lawyer '},
          if (table == 'lawyer_ratings') {'lawyer_id': 'l1', 'stars': 4},
        ]),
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
        'user': {'id': 'c1'},
      }),
    );

    final history = await CitizenHistoryRepository(client).load('c1');

    expect(selected['consultation_requests'], startsWith('id,'));
    final request = history.requests.single;
    expect((request.id, request.status), ('r1', 'accepted'));
    expect(request.lawyerName, 'Synthetic Lawyer');
    expect(request.lawyerId, 'l1');
    // This lawyer accepted it once, and has the citizen's stars already.
    expect((request.wasAccepted, request.stars), (true, 4));
    // The server gave no name for this one: the lawyer is not listed.
    expect(history.cases.single.lawyerName, isNull);
    expect(history.cases.single.voiceNote?.length, '1:04');
  });
}
