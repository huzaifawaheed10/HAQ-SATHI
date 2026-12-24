import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/data/article_opening_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('only the article number is sent, and not in the address', () async {
    final sent = <(String method, String url, Object? body)>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final body = await utf8.decodeStream(request);
      sent.add((request.method, '${request.uri}', jsonDecode(body)));
      request.response.statusCode = 204;
      await request.response.close();
    });
    final client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);

    await SupabaseArticleOpeningRepository(client).count('10A');

    final (method, url, body) = sent.single;
    expect((method, url), ('POST', '/rest/v1/rpc/count_article_opening'));
    expect(body, {'p_article_no': '10A'});
  });
}
