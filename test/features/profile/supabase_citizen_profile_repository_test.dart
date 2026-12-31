import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Exercise the installed SDK with synthetic responses on loopback only.
void main() {
  late SupabaseClient client;
  late CitizenProfileRepository repository;
  late bool sentAsFirst;
  final requests = <({String method, Uri uri, Object? data})>[];
  final replies = <(int, Object?)>[];
  const profile = {'user_id': 'first', 'display_name': 'Test', 'city': null};
  const noRow = {
    'code': 'PGRST116',
    'details': 'Results contain 0 rows',
    'message': 'No row',
  };

  Future<void> restore(String id, {String way = 'google'}) async {
    await client.auth.recoverSession(
      jsonEncode({
        'access_token': 'synthetic-$id',
        'token_type': 'bearer',
        'user': {
          'id': id,
          'identities': [
            {'id': 'synthetic', 'user_id': id, 'provider': way},
          ],
        },
      }),
    );
  }

  setUp(() async {
    sentAsFirst = false;
    requests.clear();
    replies.clear();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      sentAsFirst =
          request.headers.value(HttpHeaders.authorizationHeader) ==
          'Bearer synthetic-first';
      final body = await utf8.decoder.bind(request).join();
      requests.add((
        method: request.method,
        uri: request.uri,
        data: body.isEmpty ? null : jsonDecode(body),
      ));
      final (status, result) = replies.isEmpty
          ? (500, null)
          : replies.removeAt(0);
      request.response.statusCode = status;
      if (result != null) {
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(result));
      }
      await request.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    await restore('first');
    repository = SupabaseCitizenProfileRepository(client);
  });

  for (final way in AuthenticationProvider.values) {
    test('knows somebody who came by ${way.name}', () async {
      await restore('first', way: way.name);
      replies.addAll([
        (200, [profile]),
        (200, {'phone': null, 'emergency_phone': null}),
      ]);
      expect((await repository.load('first')).linkedProvider, way);
    });
  }

  test(
    'loads only the owner projection and reads nullable numbers by RPC',
    () async {
      replies.addAll([
        (200, [profile]),
        (200, {'phone': '000-111', 'emergency_phone': null}),
      ]);
      final result = await repository.load('first');
      expect(result.displayName, 'Test');
      expect(result.city, isNull);
      expect(result.phone, '000-111');
      expect(result.emergencyPhone, isNull);
      expect(result.linkedProvider, AuthenticationProvider.google);
      expect(requests.first.method, 'GET');
      expect(requests.first.uri.path, '/rest/v1/profiles');
      expect(requests.first.uri.queryParameters, {
        'user_id': 'eq.first',
        'select': 'user_id,display_name,city',
      });
      expect(requests.last.uri.path, '/rest/v1/rpc/get_my_contacts');
      expect(requests.last.method, 'POST');
      expect(requests.last.data, isEmpty);
    },
  );

  test('updates only permitted columns and sends both phone values in the RPC body', () async {
    replies.addAll([
      (200, {'user_id': 'first'}),
      (204, null),
    ]);
    await repository.updateDetails('first', displayName: null, city: 'City');
    await repository.updateContacts(
      'first',
      phone: null,
      emergencyPhone: '000-333',
    );
    expect(requests.first.method, 'PATCH');
    expect(requests.first.uri.path, '/rest/v1/profiles');
    expect(requests.first.uri.queryParameters, {
      'user_id': 'eq.first',
      'select': 'user_id',
    });
    expect(requests.first.data, {'display_name': null, 'city': 'City'});
    expect(requests.last.method, 'POST');
    expect(requests.last.uri.path, '/rest/v1/rpc/set_my_contacts');
    expect(requests.last.uri.hasQuery, isFalse);
    expect(requests.last.data, {
      'p_phone': null,
      'p_emergency_phone': '000-333',
    });
  });

  test(
    'empty reads, a mismatched owner and a zero-row update fail closed',
    () async {
      replies.addAll([
        (200, []),
        (
          200,
          [
            {'user_id': 'second'},
          ],
        ),
        (200, [profile]),
        (406, noRow),
        (406, noRow),
      ]);
      for (var i = 0; i < 3; i++) {
        await expectLater(
          repository.load('first'),
          throwsA(ProfileFailure.denied),
        );
      }
      await expectLater(
        repository.updateDetails('first', displayName: null, city: null),
        throwsA(ProfileFailure.denied),
      );
      expect(
        requests.where((r) => r.uri.path.contains('contacts')),
        hasLength(1),
      );
    },
  );

  test(
    'an incomplete contact response is never treated as an empty number',
    () async {
      replies.addAll([
        (200, [profile]),
        (200, {'phone': null}),
      ]);
      await expectLater(
        repository.load('first'),
        throwsA(ProfileFailure.unavailable),
      );
    },
  );

  test(
    'a changed session blocks a stale contact mutation before sending',
    () async {
      await restore('second');
      await expectLater(
        repository.updateContacts(
          'first',
          phone: '000-444',
          emergencyPhone: null,
        ),
        throwsA(ProfileFailure.denied),
      );
      expect(requests, isEmpty);
    },
  );

  test(
    'an in-flight RPC cannot switch its target to the next session',
    () async {
      replies.add((204, null));
      final saving = repository.updateContacts(
        'first',
        phone: '000-444',
        emergencyPhone: null,
      );
      await restore('second');
      await expectLater(saving, throwsA(ProfileFailure.denied));
      expect(requests, hasLength(1));
      expect(sentAsFirst, isTrue);
    },
  );

  test('denied contact updates surface only a typed error', () async {
    replies.add((403, {'code': '42501', 'message': 'private details'}));
    await expectLater(
      repository.updateContacts(
        'first',
        phone: '000-444',
        emergencyPhone: null,
      ),
      throwsA(ProfileFailure.denied),
    );
    expect(requests, hasLength(1));
  });

  test('a name fixed by a licence application says so', () async {
    replies.add((
      403,
      {
        'code': '42501',
        'message': 'The name cannot be changed after a licence application',
      },
    ));
    await expectLater(
      repository.updateDetails('first', displayName: 'New', city: null),
      throwsA(ProfileFailure.nameLocked),
    );
  });
}
