import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/preference_store.dart';

/// Device-local preference; normal retains system text scaling.
final appLargeTextProvider = NotifierProvider<AppLargeTextController, bool>(
  AppLargeTextController.new,
);

final class AppLargeTextController extends Notifier<bool> {
  bool _changed = false;
  @override
  bool build() {
    unawaited(_restore(ref));
    return false;
  }

  Future<void> _restore(Ref scope) async {
    try {
      final value = await scope
          .read(preferenceStoreProvider)
          .read('ui.large_text');
      if (scope.mounted && !_changed && (value == 'true' || value == 'false')) {
        state = value == 'true';
      }
    } catch (_) {
      /* Retain system text scaling if storage is unavailable. */
    }
  }

  void select(bool large) {
    _changed = true;
    state = large;
    ref.read(preferenceStoreProvider).write('ui.large_text', '$large');
  }
}
