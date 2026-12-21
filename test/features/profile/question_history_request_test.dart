import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/profile/data/question_history_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'delete request uses only question history and the signed-in owner',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final requests = <({String method, Uri uri, String? authorization})>[];
      server.listen((request) async {
        requests.add((
          method: request.method,
          uri: request.uri,
          authorization: request.headers.value('authorization'),
        ));
        request.response.headers.contentType = ContentType.json;
        request.response.write('[{"id":"synthetic-row"}]');
        await request.response.close();
      });
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'synthetic-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(() async {
        await client.dispose();
        await server.close(force: true);
      });
      await client.auth.recoverSession(
        jsonEncode({
          'access_token': 'synthetic-token',
          'token_type': 'bearer',
          'user': {'id': 'synthetic-citizen'},
        }),
      );
      final repo = SupabaseQuestionHistoryRepository(client);
      expect(await repo.deleteForCitizen('synthetic-citizen'), 1);
      expect(requests, hasLength(1));
      expect(requests.single.method, 'DELETE');
      expect(requests.single.uri.path, '/rest/v1/question_history');
      expect(
        requests.single.uri.queryParameters['citizen_id'],
        'eq.synthetic-citizen',
      );
      expect(requests.single.uri.queryParameters['select'], 'id');
      expect(requests.single.authorization, 'Bearer synthetic-token');
      await expectLater(
        repo.deleteForCitizen('another-citizen'),
        throwsStateError,
      );
      expect(requests, hasLength(1));
    },
  );
}
