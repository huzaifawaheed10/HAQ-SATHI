import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/data/suspension_reason_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  for (final (sent, read) in [
    (' Synthetic reason ', 'Synthetic reason'),
    (null, null),
  ]) {
    test('reads the reason the server holds: $read', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      var path = '';
      server.listen((request) async {
        path = request.uri.path;
        request.response
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode([
              {'status': 'suspended', 'suspension_reason': sent},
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
          'user': {'id': 'owner'},
        }),
      );

      final reason = await SupabaseSuspensionReasonRepository(client)
          .reason('owner');

      expect(reason, read);
      expect(path, '/rest/v1/rpc/get_my_lawyer_application');
    });
  }
}
