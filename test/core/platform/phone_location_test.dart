import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/platform/phone_dialog_gate.dart';
import 'package:haqsathi/core/platform/phone_location.dart';

const _channel = MethodChannel('haqsathi/office_location');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <String>[];
  final searches = <Object?>[];
  late FutureOr<Object?> Function() answer;
  late PhoneDialogGate gate;
  late PhoneLocation location;

  setUp(() {
    calls.clear();
    searches.clear();
    gate = PhoneDialogGate();
    location = AndroidLocation(gate);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call.method);
          if (call.arguments case final arguments?) searches.add(arguments);
          return call.method == 'getForegroundLocation' ? await answer() : null;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null),
  );

  Future<LocationProblem?> problem() async {
    try {
      await location.read();
      return null;
    } on LocationUnavailable catch (error) {
      return error.problem;
    }
  }

  test('says where the phone is', () async {
    answer = () => {'latitude': 34.0, 'longitude': 71.5};
    expect(await location.read(), (latitude: 34.0, longitude: 71.5));
    expect(calls, ['getForegroundLocation']);
  });

  test('says why it is not known', () async {
    for (final (code, expected) in [
      ('permission_denied', LocationProblem.denied),
      ('location_disabled', LocationProblem.off),
      ('timeout', LocationProblem.notFound),
      ('unavailable', LocationProblem.notFound),
      ('cancelled', LocationProblem.notFound),
      ('busy', LocationProblem.notFound),
    ]) {
      answer = () => throw PlatformException(code: code);
      expect(await problem(), expected, reason: code);
    }
  });

  test('a place that is not on the map is not known', () async {
    for (final place in [
      null,
      {'latitude': 91.0, 'longitude': 71.5},
      {'latitude': 34.0, 'longitude': 181.0},
      {'latitude': double.nan, 'longitude': 71.5},
      {'latitude': 34.0},
    ]) {
      answer = () => place;
      expect(await problem(), LocationProblem.notFound, reason: '$place');
    }
  });

  test('a phone without the channel does not know it', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    expect(await problem(), LocationProblem.notFound);
  });

  // The phone counts it, from the moment the person allowed the location.
  test('says how long the phone may search', () async {
    answer = () => {'latitude': 34.0, 'longitude': 71.5};
    await location.read();
    await location.read(search: const Duration(seconds: 10));
    expect(searches, [
      {'milliseconds': 20000, 'exact': false},
      {'milliseconds': 10000, 'exact': false},
    ]);
  });

  // GPS finds nothing in many buildings. The phone may then answer with the
  // place that its network knows, but not for the pin of an office.
  test('says when only the exact place will do', () async {
    answer = () => {'latitude': 34.0, 'longitude': 71.5};
    await location.read(exact: true);
    expect(searches, [
      {'milliseconds': 20000, 'exact': true},
    ]);
  });

  testWidgets('gives up when the phone never answers, and tells it', (
    tester,
  ) async {
    answer = () => Completer<Object?>().future;
    LocationProblem? found;
    unawaited(
      location.read().then<void>(
        (_) {},
        onError: (Object error) =>
            found = (error as LocationUnavailable).problem,
      ),
    );
    await tester.pump(const Duration(seconds: 59));
    expect(found, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(found, LocationProblem.notFound);
    expect(calls, ['getForegroundLocation', 'cancelForegroundLocation']);
  });

  test('opens the settings that can help', () async {
    answer = () => null;
    await location.openSettings(LocationProblem.off);
    await location.openSettings(LocationProblem.denied);
    expect(calls, ['openLocationSettings', 'openLocationSettings']);
    expect(searches, [
      {'app': false},
      {'app': true},
    ]);
    // A phone without them does nothing.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    await location.openSettings(LocationProblem.off);
  });

  test('the question of Android does not count as leaving the app', () async {
    final asked = Completer<Object?>();
    answer = () => asked.future;
    final reading = location.read();
    expect(gate.pending, isTrue);
    asked.complete({'latitude': 34.0, 'longitude': 71.5});
    await reading;
    expect(gate.pending, isFalse);

    answer = () => throw PlatformException(code: 'permission_denied');
    await problem();
    expect(gate.pending, isFalse);
  });
}
