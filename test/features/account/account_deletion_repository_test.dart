import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/data/account_deletion_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('the server call', () {
    late List<String> bodies;

    /// A server that gives [answers] one after the other to the deletion, and
    /// then the last one again. [files] are those of the caller by bucket.
    Future<(SupabaseClient, List<String>)> server(
      List<(int, Object?)> answers, {
      Map<String, List<String>> files = const {},
      bool keepsFiles = false,
    }) async {
      final http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => http.close(force: true));
      final paths = <String>[];
      bodies = [];
      var asked = 0;
      final left = {
        for (final MapEntry(:key, :value) in files.entries) key: [...value],
      };
      http.listen((request) async {
        final path = request.uri.path;
        final body = await utf8.decodeStream(request);
        paths.add(path);
        bodies.add(body);
        final bucket = request.uri.pathSegments.last;
        final (int, Object?) answer;
        if (path.contains('/object/list/')) {
          answer = (
            200,
            [
              for (final name in left[bucket] ?? const <String>[])
                {
                  'name': name.split('/').last,
                  'id': 'id',
                  'updated_at': null,
                  'created_at': null,
                  'last_accessed_at': null,
                  'metadata': null,
                },
            ],
          );
        } else if (request.method == 'DELETE') {
          final gone = keepsFiles ? null : left.remove(bucket);
          answer = (
            keepsFiles ? 500 : 200,
            [
              for (final name in gone ?? const <String>[])
                {'name': name, 'bucket_id': bucket, 'id': 'id'},
            ],
          );
        } else {
          answer = answers[asked < answers.length ? asked : answers.length - 1];
          asked++;
        }
        request.response
          ..statusCode = answer.$1
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(answer.$2));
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

    Matcher failsWith(AccountDeletionFailure failure) => throwsA(
      isA<AccountDeletionError>().having((e) => e.failure, 'why', failure),
    );
    const call = '/rest/v1/rpc/delete_my_account';
    const filesFirst = (409, {'code': 'PT409', 'message': 'files'});

    test('asks the server to delete the caller', () async {
      final (client, paths) = await server([(200, null)]);
      await SupabaseAccountDeletionRepository(client).delete('owner');
      expect(paths, [call]);
    });

    test('the own files go when the server asks for it', () async {
      final (client, paths) = await server(
        [filesFirst, (200, null)],
        files: {
          'voice-notes': ['owner/a.m4a'],
          'bar-cards': ['owner/b.jpg'],
        },
      );
      await SupabaseAccountDeletionRepository(client).delete('owner');
      const storage = '/storage/v1/object';
      expect(paths, [
        call,
        '$storage/list/voice-notes',
        '$storage/voice-notes',
        '$storage/list/bar-cards',
        '$storage/bar-cards',
        call,
      ]);
      expect(jsonDecode(bodies[2]), {
        'prefixes': ['owner/a.m4a'],
      });
      expect(jsonDecode(bodies[4]), {
        'prefixes': ['owner/b.jpg'],
      });
    });

    test('a file that stays keeps the account, and that is said', () async {
      final (client, paths) = await server(
        [filesFirst],
        files: {
          'voice-notes': ['owner/a.m4a'],
        },
        keepsFiles: true,
      );
      await expectLater(
        SupabaseAccountDeletionRepository(client).delete('owner'),
        failsWith(AccountDeletionFailure.filesLeft),
      );
      expect(paths.where((path) => path == call), hasLength(1));
    });

    test('it does not go round and round over a file it cannot see', () async {
      final (client, paths) = await server([filesFirst]);
      await expectLater(
        SupabaseAccountDeletionRepository(client).delete('owner'),
        failsWith(AccountDeletionFailure.filesLeft),
      );
      expect(paths.where((path) => path == call), hasLength(1));
    });

    for (final (code, failure) in [
      ('55000', AccountDeletionFailure.lastAdmin),
      ('PGRST202', AccountDeletionFailure.notAvailable),
      ('XX000', AccountDeletionFailure.unconfirmed),
    ]) {
      test('reads the answer $code', () async {
        final (client, paths) = await server([
          (400, {'code': code, 'message': 'x'}),
        ]);
        await expectLater(
          SupabaseAccountDeletionRepository(client).delete('owner'),
          failsWith(failure),
        );
        // No file goes while the account stays.
        expect(paths, [call]);
      });
    }

    test('refuses to delete somebody who is no longer signed in', () async {
      final (client, paths) = await server([(200, null)]);
      await expectLater(
        SupabaseAccountDeletionRepository(client).delete('someone else'),
        throwsA(isA<AccountDeletionError>()),
      );
      expect(paths, isEmpty);
    });
  });
}
