import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final preferenceStoreProvider = Provider<PreferenceStore>(
  (ref) => PreferenceStore(),
);

/// Serializes writes so a rapid second selection cannot be overwritten by the first.
final class PreferenceStore {
  PreferenceStore([this._preferences]);
  final SharedPreferencesAsync? _preferences;
  Future<void> _pending = Future.value();

  Future<String?> read(String key) async =>
      (_preferences ?? SharedPreferencesAsync()).getString(key);

  void write(String key, String value) {
    _pending = _pending.then((_) async {
      try {
        await (_preferences ?? SharedPreferencesAsync()).setString(key, value);
      } catch (_) {
        // Keep the current in-memory selection if local storage is unavailable.
      }
    });
    unawaited(_pending);
  }
}
