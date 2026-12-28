import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/emergency/data/helpline_repository.dart';
import 'package:haqsathi/features/emergency/domain/helpline.dart';
import 'package:haqsathi/features/emergency/presentation/helplines_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/memory_preferences.dart';

const _women = Helpline(
  id: 'h3',
  nameEn: 'Synthetic helpline for women',
  nameUr: 'خواتین کی مصنوعی ہیلپ لائن',
  phone: '1043',
  area: 'Punjab',
  source: 'https://example.org/women',
  noteEn: 'Day and night',
  noteUr: 'دن رات',
);

class _Helplines implements HelplineRepository {
  List<Helpline>? copy;
  Completer<List<Helpline>> answer = Completer();

  @override
  Future<List<Helpline>?> onPhone() async => copy;

  @override
  Future<List<Helpline>> load() => answer.future;
}

void main() {
  test('the numbers of the app have a source and both languages', () {
    expect(bundledHelplines.map((line) => line.phone), ['1099', '15']);
    for (final line in bundledHelplines) {
      expect(Uri.parse(line.source).scheme, 'https');
      expect(line.nameUr, isNotEmpty);
      expect(line.noteEn == null, line.noteUr == null);
    }
  });

  test('the server gives them in the order they were added, and the phone '
      'keeps them', () async {
    final asked = <Uri>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      asked.add(request.uri);
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode([
          {
            'id': 'h3',
            'name_en': 'Synthetic helpline for women',
            'name_ur': 'خواتین کی مصنوعی ہیلپ لائن',
            'phone': '1043',
            'jurisdiction': 'Punjab',
            'source_url': 'https://example.org/women',
            'note_en': 'Day and night',
            'note_ur': 'دن رات',
          },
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
    final phone = MemoryPreferences();
    final repository = SupabaseHelplineRepository(() => client, phone);

    expect(await repository.onPhone(), isNull);
    expect(await repository.load(), [_women]);
    expect(asked.single.queryParameters['active'], 'eq.true');
    expect(asked.single.queryParameters['order'], startsWith('created_at.asc'));
    expect(await repository.onPhone(), [_women]);

    phone.values.updateAll((_, _) => '[{"id": 1}]');
    expect(await repository.onPhone(), isNull);
  });

  group('the guide shows', () {
    late _Helplines repository;
    late ProviderContainer container;

    Future<void> open() async {
      container = ProviderContainer(
        overrides: [helplineRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      container.listen(helplinesProvider, (_, _) {});
      // At once, before anything was read.
      expect(container.read(helplinesProvider), bundledHelplines);
      await pumpEventQueue();
    }

    setUp(() => repository = _Helplines());

    test('the copy on the phone, then what the server says', () async {
      repository.copy = [bundledHelplines.first];
      await open();
      expect(container.read(helplinesProvider), [bundledHelplines.first]);

      repository.answer.complete([_women]);
      await pumpEventQueue();
      expect(container.read(helplinesProvider), [_women]);
    });

    test('the numbers of the app without internet', () async {
      await open();
      repository.answer.completeError(const SocketException('offline'));
      await pumpEventQueue();
      expect(container.read(helplinesProvider), bundledHelplines);
    });

    test('never an empty list', () async {
      repository.copy = const [];
      await open();
      repository.answer.complete(const []);
      await pumpEventQueue();
      expect(container.read(helplinesProvider), bundledHelplines);
    });
  });
}
