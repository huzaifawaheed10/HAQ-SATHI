import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'office pin RPC requires a matching session and explicit valid sharing',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final requests = <({String path, Map<String, dynamic> body})>[];
      server.listen((request) async {
        final body = await utf8.decoder.bind(request).join();
        requests.add((
          path: request.uri.path,
          body: jsonDecode(body) as Map<String, dynamic>,
        ));
        request.response.headers.contentType = ContentType.json;
        request.response.write('null');
        await request.response.close();
      });
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'synthetic',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(() async {
        await client.dispose();
        await server.close(force: true);
      });
      await client.auth.recoverSession(
        jsonEncode({
          'access_token': 'synthetic',
          'token_type': 'bearer',
          'user': {'id': 'owner'},
        }),
      );
      final repository = SupabaseLawyerProfileRepository(client);
      await expectLater(
        repository.setOfficePin(
          'owner',
          share: true,
          latitude: 91,
          longitude: 73,
        ),
        throwsFormatException,
      );
      await expectLater(
        repository.setOfficePin(
          'other',
          share: true,
          latitude: 33,
          longitude: 73,
        ),
        throwsStateError,
      );
      expect(requests, isEmpty);
      await repository.setOfficePin(
        'owner',
        share: true,
        latitude: 33,
        longitude: 73,
      );
      expect(requests.single.path, '/rest/v1/rpc/set_my_lawyer_office_pin');
      expect(requests.single.body, {
        'p_share_pin': true,
        'p_latitude': 33,
        'p_longitude': 73,
      });
      await repository.setOfficePin('owner', share: false);
      expect(requests.last.body, {
        'p_share_pin': false,
        'p_latitude': null,
        'p_longitude': null,
      });
    },
  );
}
