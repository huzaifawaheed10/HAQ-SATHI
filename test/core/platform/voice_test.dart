import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/platform/phone_dialog_gate.dart';
import 'package:haqsathi/core/platform/voice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('haqsathi/voice');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  late List<MethodCall> calls;
  late PhoneDialogGate gate;
  late AndroidVoice voice;
  Object? answer;
  setUp(() {
    calls = [];
    gate = PhoneDialogGate();
    voice = AndroidVoice(gate);
    answer = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return answer;
    });
  });

  Matcher failsWith(VoiceProblem problem) => throwsA(
    isA<VoiceUnavailable>().having((e) => e.problem, 'problem', problem),
  );

  test(
    'records at most a minute and gives the sound with its length',
    () async {
      var held = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'record') held = gate.pending;
        return call.method == 'stop'
            ? {
                'bytes': Uint8List.fromList([1, 2, 3]),
                'milliseconds': 23600,
              }
            : null;
      });

      await voice.record();
      final recording = await voice.stopRecording();

      expect(calls.map((call) => call.method), ['record', 'stop']);
      expect(calls.first.arguments, {'milliseconds': 60000});
      // Android's question about the microphone does not count as leaving.
      expect(held, isTrue);
      expect(gate.pending, isFalse);
      expect(recording!.bytes, [1, 2, 3]);
      expect(recording.seconds, 24);
    },
  );

  test('a length is never less than a second or more than a minute', () async {
    Future<int> secondsOf(int milliseconds) async {
      answer = {
        'bytes': Uint8List.fromList([1]),
        'milliseconds': milliseconds,
      };
      return (await voice.stopRecording())!.seconds;
    }

    expect(await secondsOf(200), 1);
    expect(await secondsOf(60400), 60);
  });

  test('nothing was recorded', () async {
    expect(await voice.stopRecording(), isNull);
    answer = {'bytes': Uint8List(0), 'milliseconds': 900};
    expect(await voice.stopRecording(), isNull);
  });

  test('plays a sound and stops it', () async {
    await voice.play(Uint8List.fromList([4, 5]));
    await voice.stopPlaying();
    await voice.discard();
    expect(calls.map((call) => call.method), [
      'play',
      'stopPlaying',
      'discard',
    ]);
    expect(calls.first.arguments, {
      'bytes': [4, 5],
    });
  });

  test('a refused microphone is told apart from a failure', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'denied'),
    );
    await expectLater(voice.record(), failsWith(VoiceProblem.denied));
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'unavailable'),
    );
    await expectLater(voice.record(), failsWith(VoiceProblem.unavailable));
    await expectLater(
      voice.play(Uint8List(1)),
      failsWith(VoiceProblem.unavailable),
    );
  });

  test('a phone that is not Android cannot record', () async {
    messenger.setMockMethodCallHandler(channel, null);
    await expectLater(voice.record(), failsWith(VoiceProblem.unavailable));
    // Ending what never began is no failure.
    await voice.stopPlaying();
    await voice.discard();
  });
}
