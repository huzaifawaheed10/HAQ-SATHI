import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A short list that is kept on the phone, such as the last answer of the
/// server for the time without internet.
final class PhoneCopy {
  const PhoneCopy(this.key, [this._preferences]);
  final String key;
  final SharedPreferencesAsync? _preferences;

  SharedPreferencesAsync get _phone => _preferences ?? SharedPreferencesAsync();

  /// The rows as [read] makes them, or null when there is no usable copy.
  Future<List<T>?> read<T>(T Function(Map<String, dynamic> row) parse) async {
    try {
      final raw = await _phone.getString(key);
      if (raw == null) return null;
      return [
        for (final row in jsonDecode(raw) as List)
          parse(row as Map<String, dynamic>),
      ];
    } catch (_) {
      return null;
    }
  }

  Future<void> write(List<Map<String, dynamic>> rows) async {
    try {
      await _phone.setString(key, jsonEncode(rows));
    } catch (_) {
      // Without a copy the next time without internet shows what came with
      // the app.
    }
  }

  Future<void> clear() async => _phone.remove(key);
}
