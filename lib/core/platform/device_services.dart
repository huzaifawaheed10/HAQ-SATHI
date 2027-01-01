import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

/// A position held in memory only. Never stored, logged or uploaded, except
/// when a lawyer deliberately publishes an office pin.
typedef GeoPoint = ({double latitude, double longitude});

enum LocationResult { granted, denied, deniedForever, serviceOff, failed }

class LocationService {
  const LocationService();

  /// Call only from a user action: this may show the permission prompt.
  Future<(LocationResult, GeoPoint?)> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return (LocationResult.serviceOff, null);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return (LocationResult.deniedForever, null);
      }
      if (permission == LocationPermission.denied) {
        return (LocationResult.denied, null);
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return (
        LocationResult.granted,
        (latitude: position.latitude, longitude: position.longitude),
      );
    } catch (_) {
      return (LocationResult.failed, null);
    }
  }

  Future<void> openSettings() => Geolocator.openAppSettings();
}

final locationServiceProvider = Provider((ref) => const LocationService());

/// Hands over to the phone's own apps. Each returns false if none can open it.
class ExternalApps {
  const ExternalApps();

  Future<bool> call(String phone) =>
      _open(Uri(scheme: 'tel', path: _digits(phone)));

  /// Opens the message composer. The person still has to press Send.
  Future<bool> composeSms(String phone, String body) => _open(
    Uri.parse('sms:${_digits(phone)}?body=${Uri.encodeComponent(body)}'),
  );

  Future<bool> whatsApp(String phone) =>
      _open(Uri.parse('https://wa.me/${internationalDigits(phone)}'));

  Future<bool> directions({GeoPoint? pin, String? address}) => _open(
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': pin == null
          ? address ?? ''
          : '${pin.latitude},${pin.longitude}',
    }),
  );

  Future<bool> web(String url) => _open(Uri.parse(url));

  Future<bool> email(String address) =>
      _open(Uri(scheme: 'mailto', path: address));

  Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static String _digits(String phone) =>
      phone.replaceAll(RegExp(r'[^0-9+]'), '');

  /// Pakistani local numbers (03xx…) become 923xx… for WhatsApp links.
  static String internationalDigits(String phone) {
    final digits = phone.replaceAll(RegExp('[^0-9]'), '');
    if (digits.startsWith('00')) return digits.substring(2);
    if (digits.startsWith('0')) return '92${digits.substring(1)}';
    return digits;
  }
}

final externalAppsProvider = Provider((ref) => const ExternalApps());

/// Reads a summary aloud with the phone's text-to-speech engine.
class Narrator {
  final FlutterTts _tts = FlutterTts();

  /// Returns false when the phone has no voice for the language.
  Future<bool> speak(String text, {required bool urdu}) async {
    try {
      final language = urdu ? 'ur-PK' : 'en-US';
      if (await _tts.isLanguageAvailable(language) != true) return false;
      await _tts.setLanguage(language);
      await _tts.setSpeechRate(0.45);
      await _tts.stop();
      return await _tts.speak(text) == 1;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

final narratorProvider = Provider<Narrator>((ref) {
  final narrator = Narrator();
  ref.onDispose(narrator.stop);
  return narrator;
});

/// Turns speech into text with the phone's recogniser. No audio is stored.
class SpeechInput {
  final SpeechToText _speech = SpeechToText();

  Future<bool> start({
    required bool urdu,
    required void Function(String words) onWords,
    required void Function() onDone,
  }) async {
    try {
      final ready = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') onDone();
        },
        onError: (_) => onDone(),
      );
      if (!ready) return false;
      await _speech.listen(
        onResult: (result) => onWords(result.recognizedWords),
        listenOptions: SpeechListenOptions(
          localeId: urdu ? 'ur_PK' : 'en_US',
          partialResults: true,
          cancelOnError: true,
          listenFor: const Duration(seconds: 45),
          pauseFor: const Duration(seconds: 4),
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() => _speech.stop();
}

final speechInputProvider = Provider((ref) => SpeechInput());
