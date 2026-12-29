import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/supabase/own_files.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('finds the files in the own folder and one folder below', () async {
    final asked = <String>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    Map<String, Object?> item(String name, {bool folder = false}) => {
      'name': name,
      'id': folder ? null : 'id-$name',
      'updated_at': null,
      'created_at': null,
      'last_accessed_at': null,
      'metadata': null,
    };
    server.listen((request) async {
      final body = jsonDecode(await utf8.decodeStream(request)) as Map;
      final folder = body['prefix'] as String;
      asked.add(folder);
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode(switch (folder) {
          'u1' => [
            item('card.jpg'),
            item('case-1', folder: true),
            item('case-2', folder: true),
          ],
          'u1/case-1' => [item('a.m4a'), item('b.m4a')],
          _ => <Object>[],
        }),
      );
      await request.response.close();
    });
    final client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);

    expect(await ownFiles(client.storage.from('voice-notes'), 'u1'), [
      'u1/card.jpg',
      'u1/case-1/a.m4a',
      'u1/case-1/b.m4a',
    ]);
    expect(asked, ['u1', 'u1/case-1', 'u1/case-2']);
  });
}
