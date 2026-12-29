import 'dart:async';

import 'package:haqsathi/core/places/distance.dart';
import 'package:haqsathi/core/platform/phone_location.dart';
import 'package:haqsathi/core/platform/speech_input.dart';

/// Answers what a test wants to be heard.
final class FakeSpeech implements SpeechInput {
  String? words;
  bool unavailable = false;
  final asked = <bool>[];

  @override
  Future<String?> listen({required bool urdu}) async {
    asked.add(urdu);
    if (unavailable) throw const SpeechUnavailable();
    return words;
  }
}

/// Stands where a test wants the phone to be. Peshawar, at first.
final class FakeLocation implements PhoneLocation {
  MapPoint place = (latitude: 34.008, longitude: 71.578);
  LocationProblem? problem;
  Completer<void>? searching;
  int reads = 0;
  int cancels = 0;

  /// How long the phone was last allowed to search, and for what.
  Duration? search;
  bool? exact;

  @override
  Future<MapPoint> read({
    Duration search = const Duration(seconds: 20),
    bool exact = false,
  }) async {
    reads++;
    this.search = search;
    this.exact = exact;
    await searching?.future;
    if (problem case final problem?) throw LocationUnavailable(problem);
    return place;
  }

  @override
  Future<void> cancel() async => cancels++;

  /// The settings of the phone that were opened.
  final settings = <LocationProblem>[];

  @override
  Future<void> openSettings(LocationProblem problem) async =>
      settings.add(problem);
}
