import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../places/distance.dart';
import 'phone_dialog_gate.dart';

/// Why the phone did not say where it is.
enum LocationProblem {
  /// The app may not know.
  denied,

  /// Location is switched off on the phone.
  off,

  /// There was no answer in time, or the app was left meanwhile.
  notFound,
}

final class LocationUnavailable implements Exception {
  const LocationUnavailable(this.problem);
  final LocationProblem problem;
}

/// Reads where the phone is, once, after a tap. Whoever reads it must not
/// save it.
abstract interface class PhoneLocation {
  /// Throws [LocationUnavailable]. Asks for the permission when it is missing,
  /// and then looks for the place for as long as [search].
  ///
  /// GPS finds nothing in many buildings. The answer may then be the place
  /// that the phone knows from its network, unless it must be [exact].
  Future<MapPoint> read({Duration search, bool exact});

  /// Ends a [read] that still waits.
  Future<void> cancel();

  /// Opens the settings of the phone where the person can end [problem].
  Future<void> openSettings(LocationProblem problem);
}

final phoneLocationProvider = Provider<PhoneLocation>(
  (ref) => AndroidLocation(ref.watch(phoneDialogGateProvider)),
);

final class AndroidLocation implements PhoneLocation {
  const AndroidLocation(this._gate);
  final PhoneDialogGate _gate;
  static const _channel = MethodChannel('haqsathi/office_location');

  @override
  Future<MapPoint> read({
    Duration search = const Duration(seconds: 20),
    bool exact = false,
  }) => _gate.during(() async {
    final Map<String, dynamic>? place;
    try {
      place = await _channel
          .invokeMapMethod<String, dynamic>('getForegroundLocation', {
            'milliseconds': search.inMilliseconds,
            'exact': exact,
          })
          // For a phone that never answers.
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      unawaited(cancel());
      throw const LocationUnavailable(LocationProblem.notFound);
    } on PlatformException catch (error) {
      throw LocationUnavailable(switch (error.code) {
        'permission_denied' => LocationProblem.denied,
        'location_disabled' => LocationProblem.off,
        _ => LocationProblem.notFound,
      });
    } on MissingPluginException {
      throw const LocationUnavailable(LocationProblem.notFound);
    }
    final (latitude, longitude) = (place?['latitude'], place?['longitude']);
    if (latitude is! num ||
        longitude is! num ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      throw const LocationUnavailable(LocationProblem.notFound);
    }
    return (latitude: latitude.toDouble(), longitude: longitude.toDouble());
  });

  @override
  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancelForegroundLocation');
    } catch (_) {
      // Nothing was waiting.
    }
  }

  @override
  Future<void> openSettings(LocationProblem problem) async {
    try {
      await _channel.invokeMethod<void>('openLocationSettings', {
        // A permission that was refused is changed in the settings of the app.
        'app': problem == LocationProblem.denied,
      });
    } catch (_) {
      // The screen still offers a city.
    }
  }
}
