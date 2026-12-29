import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/platform/voice.dart';
import 'package:haqsathi/features/cases/data/voice_note_repository.dart';
import 'package:haqsathi/features/cases/domain/voice_note.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late List<(String method, String path, String body)> calls;
  late SupabaseVoiceNoteRepository repository;

  /// What the server answers to a path that ends like this, when not `{}`.
  late Map<String, (int, Object?)> answers;

  setUp(() async {
    calls = [];
    answers = {};
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final bytes = await request.fold(
        <int>[],
        (all, part) => all..addAll(part),
      );
      final path = request.uri.path;
      calls.add((
        request.method,
        path,
        utf8.decode(bytes, allowMalformed: true),
      ));
      final (status, body) = answers.entries
          .firstWhere(
            (entry) => '${request.method} $path'.contains(entry.key),
            orElse: () => const MapEntry('', (200, {'Key': 'synthetic'})),
          )
          .value;
      request.response.statusCode = status;
      if (body is Uint8List) {
        request.response.add(body);
      } else {
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(body));
      }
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
        'user': {'id': 'l1'},
      }),
    );
    repository = SupabaseVoiceNoteRepository(client);
  });

  final recording = VoiceRecording(Uint8List.fromList([1, 2, 3]), 24);
  Matcher failsWith(VoiceNoteProblem problem) => throwsA(
    isA<VoiceNoteFailure>().having((e) => e.problem, 'problem', problem),
  );

  test('puts the sound in the private storage, then on the case', () async {
    answers = {'save_case_voice_note': (200, null)};
    await repository.save('l1', 'k1', recording);

    expect(calls, hasLength(2));
    expect(calls[0].$1, 'POST');
    expect(
      calls[0].$2,
      matches(
        RegExp(r'^/storage/v1/object/voice-notes/l1/k1/[0-9a-f-]{36}\.m4a$'),
      ),
    );
    final saved = jsonDecode(calls[1].$3) as Map<String, dynamic>;
    expect(saved['p_case_id'], 'k1');
    expect(saved['p_seconds'], 24);
    expect(calls[0].$2, endsWith('/${saved['p_object_path']}'));
  });

  test('deletes the file that it replaced', () async {
    answers = {
      'save_case_voice_note': (200, 'l1/k1/old.m4a'),
      'DELETE': (200, <Object>[]),
    };
    await repository.save('l1', 'k1', recording);
    expect(calls.last.$1, 'DELETE');
    expect(calls.last.$3, contains('l1/k1/old.m4a'));
  });

  test('a file that no case took is deleted again', () async {
    answers = {
      'save_case_voice_note': (403, {'code': 'PT403', 'message': 'blocked'}),
      'DELETE': (200, <Object>[]),
    };
    await expectLater(
      repository.save('l1', 'k1', recording),
      failsWith(VoiceNoteProblem.blocked),
    );
    expect(calls.last.$1, 'DELETE');
    expect(calls.last.$3, contains('l1/k1/'));
  });

  test(
    'without a clear answer the file stays, for the case may hold it',
    () async {
      answers = {'save_case_voice_note': (502, 'gateway')};
      await expectLater(
        repository.save('l1', 'k1', recording),
        failsWith(VoiceNoteProblem.notDone),
      );
      expect(calls.map((call) => call.$1), ['POST', 'POST']);
    },
  );

  test('without the file nothing goes on the case', () async {
    answers = {
      'POST /storage': (400, {'message': 'refused'}),
    };
    await expectLater(
      repository.save('l1', 'k1', recording),
      failsWith(VoiceNoteProblem.notDone),
    );
    expect(calls, hasLength(1));
  });

  test('removes it from the case and from the storage', () async {
    answers = {
      'remove_case_voice_note': (200, 'l1/k1/a.m4a'),
      'DELETE': (200, <Object>[]),
    };
    await repository.remove('l1', 'k1');
    expect(calls.map((call) => call.$1), ['POST', 'DELETE']);
    expect(calls.last.$3, contains('l1/k1/a.m4a'));
  });

  test('gives the sound of a voice note', () async {
    answers = {
      'GET /storage': (200, Uint8List.fromList([7, 8])),
    };
    expect(await repository.sound('l1', 'l1/k1/a.m4a'), [7, 8]);
    expect(calls.single.$2, contains('voice-notes/l1/k1/a.m4a'));
  });

  test('another account gets and saves nothing', () async {
    await expectLater(
      repository.save('someone', 'k1', recording),
      failsWith(VoiceNoteProblem.notDone),
    );
    await expectLater(
      repository.sound('someone', 'l1/k1/a.m4a'),
      failsWith(VoiceNoteProblem.notDone),
    );
    expect(calls, isEmpty);
  });
}
