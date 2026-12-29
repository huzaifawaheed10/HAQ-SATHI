import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'phone_dialog_gate.dart';

/// The longest voice note, as on the server.
const voiceNoteMaxSeconds = 60;

enum VoiceProblem {
  /// The person did not allow the microphone.
  denied,
  unavailable,
}

final class VoiceUnavailable implements Exception {
  const VoiceUnavailable(this.problem);
  final VoiceProblem problem;
}

/// A sound that was just recorded. It is only in memory.
final class VoiceRecording {
  const VoiceRecording(this.bytes, this.seconds);
  final Uint8List bytes;
  final int seconds;
}

/// The microphone and the loudspeaker of the phone.
abstract interface class PhoneVoice {
  /// Starts to record, after Android's question about the microphone. It ends
  /// by itself after [voiceNoteMaxSeconds]. Throws [VoiceUnavailable].
  Future<void> record();

  /// Ends the recording and gives it, or null when nothing was recorded.
  /// Throws [VoiceUnavailable].
  Future<VoiceRecording?> stopRecording();

  /// Ends the recording and forgets it.
  Future<void> discard();

  /// Plays [sound] and completes when it ended or was stopped. Throws
  /// [VoiceUnavailable].
  Future<void> play(Uint8List sound);
  Future<void> stopPlaying();
}

final phoneVoiceProvider = Provider<PhoneVoice>(
  (ref) => AndroidVoice(ref.watch(phoneDialogGateProvider)),
);

final class AndroidVoice implements PhoneVoice {
  const AndroidVoice(this._gate);
  final PhoneDialogGate _gate;
  static const _channel = MethodChannel('haqsathi/voice');

  Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      throw VoiceUnavailable(
        error.code == 'denied' ? VoiceProblem.denied : VoiceProblem.unavailable,
      );
    } on MissingPluginException {
      throw const VoiceUnavailable(VoiceProblem.unavailable);
    }
  }

  @override
  Future<void> record() => _gate.during(
    () => _call<void>('record', {'milliseconds': voiceNoteMaxSeconds * 1000}),
  );

  @override
  Future<VoiceRecording?> stopRecording() async {
    final answer = await _call<Map<Object?, Object?>>('stop');
    if (answer
        case {
          'bytes': final Uint8List bytes,
          'milliseconds': final int milliseconds,
        }
        when bytes.isNotEmpty) {
      return VoiceRecording(
        bytes,
        (milliseconds / 1000).round().clamp(1, voiceNoteMaxSeconds),
      );
    }
    return null;
  }

  @override
  Future<void> discard() => _end('discard');

  @override
  Future<void> play(Uint8List sound) => _call<void>('play', {'bytes': sound});

  @override
  Future<void> stopPlaying() => _end('stopPlaying');

  /// Ending what is not there is no failure.
  Future<void> _end(String method) async {
    try {
      await _call<void>(method);
    } on VoiceUnavailable {
      // Nothing was recorded or played.
    }
  }
}
