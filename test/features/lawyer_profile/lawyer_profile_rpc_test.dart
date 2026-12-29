import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/requested_order.dart';

void main() {
  test('practice areas run from A to Z by their English names', () async {
    final answers = <String, List<Map<String, dynamic>>>{
      'lawyer_public_profiles': [
        {
          'user_id': 'owner',
          'display_name': 'Synthetic Lawyer',
          'available': true,
          'accepts_pro_bono': false,
          'experience_years': 3,
          'consultation_fee_paisa': 10000,
          'cases_handled': 16,
        },
      ],
      'get_my_lawyer_application': [
        {
          'status': 'verified',
          'verified_license': 'TEST-1',
          'bar_council': 'Synthetic Council',
        },
      ],
      'get_my_contacts': [{}],
      'practice_areas': [
        {'id': 1, 'name_en': 'Family', 'name_ur': 'خاندانی'},
        {'id': 2, 'name_en': 'Tax', 'name_ur': 'ٹیکس'},
        {'id': 3, 'name_en': 'Bail', 'name_ur': 'ضمانت'},
      ],
    };
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final rows = answers[request.uri.pathSegments.last] ?? const [];
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(inRequestedOrder(request.uri, rows)));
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

    final profile = await SupabaseLawyerProfileRepository(client).load('owner');

    expect(
      [for (final area in profile.practiceAreas) area.english],
      ['Bail', 'Family', 'Tax'],
    );
    expect(profile.casesHandled, 16);
  });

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
