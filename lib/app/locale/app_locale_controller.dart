import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/preference_store.dart';

/// A device-local UI preference. It carries no account or authorization data.
final appLocaleProvider = NotifierProvider<AppLocaleController, Locale?>(
  AppLocaleController.new,
);

final class AppLocaleController extends Notifier<Locale?> {
  bool _changed = false;
  @override
  Locale? build() {
    final scope = ref;
    unawaited(_restore(scope));
    return null;
  }

  Future<void> _restore(Ref scope) async {
    try {
      final value = await scope
          .read(preferenceStoreProvider)
          .read('ui.language');
      if (scope.mounted && !_changed && (value == 'en' || value == 'ur')) {
        state = Locale(value!);
      }
    } catch (_) {
      /* Use the device locale when storage is unavailable. */
    }
  }

  void select(String languageCode) {
    if (languageCode == 'en' || languageCode == 'ur') {
      _changed = true;
      state = Locale(languageCode);
      ref.read(preferenceStoreProvider).write('ui.language', languageCode);
    }
  }
}
