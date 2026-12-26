import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/data/phone_read_aloud.dart';
import 'package:haqsathi/features/rights/domain/read_aloud.dart';

const _channel = MethodChannel('flutter_tts');

void main() {
  final calls = <String>[];
  late Set<String> available;
  late Set<String> installed;
  Completer<void>? engine;
  int spoken = 1;

  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    calls.clear();
    available = {'en-US', 'ur-PK'};
    installed = {'en-US', 'ur-PK'};
    engine = null;
    spoken = 1;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(
            call.arguments == null
                ? call.method
                : '${call.method} ${call.arguments}',
          );
          await engine?.future;
          return switch (call.method) {
            'isLanguageAvailable' => available.contains(call.arguments),
            'isLanguageInstalled' => installed.contains(call.arguments),
            'speak' => spoken,
            _ => 1,
          };
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null),
  );

  Future<void> platformSays(String method) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          _channel.name,
          _channel.codec.encodeMethodCall(MethodCall(method, 'x')),
          (_) {},
        );
  }

  Future<ReadStart> read(
    PhoneReadAloud reader, {
    bool urdu = false,
    void Function(bool)? onEnd,
  }) => reader.read('Synthetic text', urdu: urdu, onEnd: onEnd ?? (_) {});

  test('reads English with an English voice', () async {
    expect(await read(PhoneReadAloud()), ReadStart.started);
    expect(calls, [
      'isLanguageAvailable en-US',
      'setLanguage en-US',
      'speak Synthetic text',
    ]);
  });

  test('reads Urdu only with an Urdu voice that is on the phone', () async {
    expect(await read(PhoneReadAloud(), urdu: true), ReadStart.started);
    expect(calls, contains('setLanguage ur-PK'));

    calls.clear();
    installed = {'en-US'};
    expect(await read(PhoneReadAloud(), urdu: true), ReadStart.noVoice);
    expect(calls.where((call) => call.startsWith('speak')), isEmpty);
  });

  test('says there is no voice for a language the engine lacks', () async {
    available = {};
    expect(await read(PhoneReadAloud()), ReadStart.noVoice);
    expect(calls, ['isLanguageAvailable en-US']);
  });

  test('a refused or broken request is a failure', () async {
    spoken = 0;
    expect(await read(PhoneReadAloud()), ReadStart.failed);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          _channel,
          (_) async => throw PlatformException(code: 'gone'),
        );
    expect(await read(PhoneReadAloud()), ReadStart.failed);
  });

  testWidgets('an engine that never answers is a failure', (tester) async {
    engine = Completer<void>();
    ReadStart? answer;
    unawaited(read(PhoneReadAloud()).then((value) => answer = value));
    await tester.pump(const Duration(seconds: 11));
    expect(answer, ReadStart.failed);
  });

  test('tells when the reading ends or breaks off', () async {
    final ends = <bool>[];
    final reader = PhoneReadAloud();
    await read(reader, onEnd: ends.add);
    await platformSays('speak.onComplete');
    await platformSays('speak.onComplete');
    expect(ends, [false], reason: 'one reading ends once');

    await read(reader, onEnd: ends.add);
    await platformSays('speak.onError');
    expect(ends, [false, true]);
  });

  test('stop before the voice starts means nothing is spoken', () async {
    engine = Completer<void>();
    final reader = PhoneReadAloud();
    final answer = read(reader);
    final stopped = reader.stop();
    engine!.complete();
    expect(await answer, ReadStart.stopped);
    await stopped;
    expect(calls.where((call) => call.startsWith('speak')), isEmpty);
  });

  test('stop does nothing before the first reading', () async {
    await PhoneReadAloud().stop();
    expect(calls, isEmpty);
  });
}
