import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/preference_store.dart';

/// Device-local appearance preference; initially follows the device setting.
final appThemeModeProvider =
    NotifierProvider<AppThemeModeController, ThemeMode>(
      AppThemeModeController.new,
    );

final class AppThemeModeController extends Notifier<ThemeMode> {
  bool _changed = false;
  @override
  ThemeMode build() {
    unawaited(_restore(ref));
    return ThemeMode.system;
  }

  Future<void> _restore(Ref scope) async {
    try {
      final value = await scope.read(preferenceStoreProvider).read('ui.theme');
      if (scope.mounted && !_changed && (value == 'dark' || value == 'light')) {
        state = value == 'dark' ? ThemeMode.dark : ThemeMode.light;
      }
    } catch (_) {
      /* Follow the system if storage is unavailable. */
    }
  }

  void selectDark(bool enabled) {
    _changed = true;
    state = enabled ? ThemeMode.dark : ThemeMode.light;
    ref
        .read(preferenceStoreProvider)
        .write('ui.theme', enabled ? 'dark' : 'light');
  }
}
