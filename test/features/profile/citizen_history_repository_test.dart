import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('a sent request keeps its id, so that its card can act on it', () async {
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
              'description': 'Synthetic request',
              'status': 'accepted',
              'purpose': 'consultation',
              'created_at': '2099-01-02T09:00:00Z',
            },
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
  });
}
