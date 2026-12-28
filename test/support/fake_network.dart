import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:haqsathi/app/connectivity/connectivity_status.dart';

/// The connection of the phone, switched by a test.
final class FakeNetwork implements ConnectivityRepository {
  bool online = true;
  final changes = StreamController<bool>.broadcast();

  void turn(bool value) {
    online = value;
    changes.add(value);
  }

  late final overrides = <Override>[
    connectivityRepositoryProvider.overrideWithValue(this),
    onlineStatusProvider.overrideWith((ref) async* {
      yield online;
      yield* changes.stream;
    }),
  ];

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> onlineChanges() => changes.stream;
}
