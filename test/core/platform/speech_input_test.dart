import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/platform/phone_dialog_gate.dart';
import 'package:haqsathi/core/platform/speech_input.dart';

const _channel = MethodChannel('haqsathi/speech');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final asked = <String>[];
  late Object? Function() answer;
  late PhoneDialogGate gate;
  late SpeechInput speech;
  bool? heldWhileOpen;

  setUp(() {
    asked.clear();
    heldWhileOpen = null;
    gate = PhoneDialogGate();
    speech = AndroidSpeechInput(gate);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          asked.add('${call.method} ${call.arguments}');
          heldWhileOpen = gate.pending;
          return answer();
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null),
  );

  test('gives the words, heard in the language of the app', () async {
    answer = () => ' police took my brother ';
    expect(await speech.listen(urdu: false), 'police took my brother');
    answer = () => 'پولیس بھائی کو لے گئی';
    expect(await speech.listen(urdu: true), 'پولیس بھائی کو لے گئی');
    expect(asked, ['listen {language: en-PK}', 'listen {language: ur-PK}']);
    expect(heldWhileOpen, isTrue);
    expect(gate.pending, isFalse);
  });

  test('nothing said is no words', () async {
    answer = () => null;
    expect(await speech.listen(urdu: false), isNull);
    answer = () => '  ';
    expect(await speech.listen(urdu: false), isNull);
  });

  test('a phone without speech recognition says so', () async {
    answer = () => throw PlatformException(code: 'unavailable');
    await expectLater(
      speech.listen(urdu: false),
      throwsA(isA<SpeechUnavailable>()),
    );
    expect(gate.pending, isFalse);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    await expectLater(
      speech.listen(urdu: false),
      throwsA(isA<SpeechUnavailable>()),
    );
  });
}
