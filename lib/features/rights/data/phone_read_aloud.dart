import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../domain/read_aloud.dart';

final readAloudProvider = Provider<ReadAloud>((ref) => PhoneReadAloud());

/// [ReadAloud] with the phone's text-to-speech engine.
class PhoneReadAloud implements ReadAloud {
  /// An engine that is missing or broken can leave a request unanswered.
  static const _limit = Duration(seconds: 10);

  FlutterTts? _tts;
  void Function(bool failed)? _onEnd;

  /// Counts calls to [stop], so that a reading which is still being prepared
  /// knows it was called off.
  int _stops = 0;

  FlutterTts get _engine => _tts ??= FlutterTts()
    ..setCompletionHandler(() => _end(false))
    ..setErrorHandler((_) => _end(true));

  void _end(bool failed) {
    final onEnd = _onEnd;
    _onEnd = null;
    onEnd?.call(failed);
  }

  @override
  Future<ReadStart> read(
    String text, {
    required bool urdu,
    required void Function(bool failed) onEnd,
  }) async {
    final stops = _stops;
    final language = urdu ? 'ur-PK' : 'en-US';
    try {
      final tts = _engine;
      var voice =
          await tts.isLanguageAvailable(language).timeout(_limit) == true;
      // An engine can offer Urdu before its voice is on the phone, and would
      // then stay silent.
      if (voice && urdu) {
        voice = await tts.isLanguageInstalled(language).timeout(_limit) == true;
      }
      if (!voice) return ReadStart.noVoice;
      await tts.setLanguage(language).timeout(_limit);
      if (stops != _stops) return ReadStart.stopped;
      _onEnd = onEnd;
      return await tts.speak(text).timeout(_limit) == 1
          ? ReadStart.started
          : ReadStart.failed;
    } catch (_) {
      return ReadStart.failed;
    }
  }

  @override
  Future<void> stop() async {
    _stops++;
    _onEnd = null;
    try {
      await _tts?.stop().timeout(_limit);
    } catch (_) {
      // Nothing to tell: the article is closed or the button is back.
    }
  }
}
