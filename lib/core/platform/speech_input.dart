import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'phone_dialog_gate.dart';

/// The phone has no speech recognition, or it failed.
final class SpeechUnavailable implements Exception {
  const SpeechUnavailable();
}

/// Turns speech into text with the phone's own speech recognition. The app
/// gets only the text, never the sound.
abstract interface class SpeechInput {
  /// The words, or null when nothing was said. Throws [SpeechUnavailable].
  Future<String?> listen({required bool urdu});
}

final speechInputProvider = Provider<SpeechInput>(
  (ref) => AndroidSpeechInput(ref.watch(phoneDialogGateProvider)),
);

final class AndroidSpeechInput implements SpeechInput {
  const AndroidSpeechInput(this._gate);
  final PhoneDialogGate _gate;
  static const _channel = MethodChannel('haqsathi/speech');

  @override
  Future<String?> listen({required bool urdu}) => _gate.during(() async {
    try {
      final words = await _channel.invokeMethod<String>('listen', {
        'language': urdu ? 'ur-PK' : 'en-PK',
      });
      final text = words?.trim() ?? '';
      return text.isEmpty ? null : text;
    } on PlatformException {
      throw const SpeechUnavailable();
    } on MissingPluginException {
      throw const SpeechUnavailable();
    }
  });
}
