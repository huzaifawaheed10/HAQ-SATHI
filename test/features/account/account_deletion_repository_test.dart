import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/data/account_deletion_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('the server call', () {
    Future<(SupabaseClient, List<String>)> server(
      int status,
      Object? body,
    ) async {
      final http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => http.close(force: true));
      final paths = <String>[];
      http.listen((request) async {
        paths.add(request.uri.path);
        request.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(body));
        await request.response.close();
      });
      final client = SupabaseClient(
        'http://127.0.0.1:${http.port}',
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
      return (client, paths);
    }

    test('asks the server to delete the caller', () async {
      final (client, paths) = await server(200, null);
      await SupabaseAccountDeletionRepository(client).delete('owner');
      expect(paths, ['/rest/v1/rpc/delete_my_account']);
    });

    for (final (code, failure) in [
      ('55000', AccountDeletionFailure.lastAdmin),
      ('PGRST202', AccountDeletionFailure.notAvailable),
      ('XX000', AccountDeletionFailure.unconfirmed),
    ]) {
      test('reads the answer $code', () async {
        final (client, _) = await server(400, {'code': code, 'message': 'x'});
        await expectLater(
          SupabaseAccountDeletionRepository(client).delete('owner'),
          throwsA(
            isA<AccountDeletionError>().having(
              (e) => e.failure,
              'why',
              failure,
            ),
          ),
        );
      });
    }

    test('refuses to delete somebody who is no longer signed in', () async {
      final (client, paths) = await server(200, null);
      await expectLater(
        SupabaseAccountDeletionRepository(client).delete('someone else'),
        throwsA(isA<AccountDeletionError>()),
      );
      expect(paths, isEmpty);
    });
  });
}
