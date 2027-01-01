import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// A sign-in server on this computer. It keeps what it was asked and gives the
/// answer that a test chose, so that the real package is tested with it.
final class AuthServer {
  AuthServer._(this._server) {
    _server.listen((request) async {
      final body = await utf8.decodeStream(request);
      asked.add((
        way: '${request.method} ${request.uri.path}',
        body: body.isEmpty ? const <String, Object>{} : jsonDecode(body) as Map,
        key: request.headers.value('apikey'),
      ));
      final (status, answer) =
          answers[request.uri.path] ?? (404, const <String, Object>{});
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..headers.set('x-supabase-api-version', '2024-01-01')
        ..write(answer is String ? answer : jsonEncode(answer));
      await request.response.close();
    });
  }

  static Future<AuthServer> start() async =>
      AuthServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  static const key = 'synthetic-public-key';

  final HttpServer _server;
  final asked = <({String way, Map<dynamic, dynamic> body, String? key})>[];

  /// The status and the body for each path.
  final answers = <String, (int, Object)>{};

  void fails(String path, int status, String code) => answers[path] = (
    status,
    {'code': code, 'message': 'words of the server'},
  );

  late final client = SupabaseClient(
    'http://127.0.0.1:${_server.port}',
    key,
    authOptions: AuthClientOptions(
      autoRefreshToken: false,
      pkceAsyncStorage: _Memory(),
    ),
  );

  Future<void> stop() async {
    await client.dispose();
    await _server.close(force: true);
  }
}

final class _Memory extends GotrueAsyncStorage {
  final _items = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _items[key];

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _items[key] = value;

  @override
  Future<void> removeItem({required String key}) async => _items.remove(key);
}
