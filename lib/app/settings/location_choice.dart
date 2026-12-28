import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'preference_store.dart';

/// Whether "Near Me" may ask the phone where it is. The choice is kept on this
/// phone. Even when it is on, the place is read only after a tap.
final useLocationProvider = NotifierProvider<UseLocationController, bool>(
  UseLocationController.new,
);

final class UseLocationController extends Notifier<bool> {
  static const _key = 'ui.use_location';
  bool _changed = false;

  @override
  bool build() {
    unawaited(_restore(ref));
    return true;
  }

  Future<void> _restore(Ref scope) async {
    try {
      final value = await scope.read(preferenceStoreProvider).read(_key);
      if (scope.mounted && !_changed && value == 'false') state = false;
    } catch (_) {
      // Near Me still asks the phone for its permission.
    }
  }

  void select(bool allowed) {
    _changed = true;
    state = allowed;
    ref.read(preferenceStoreProvider).write(_key, '$allowed');
  }
}
