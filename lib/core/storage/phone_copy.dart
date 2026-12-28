import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The last answer of the server to a question that is the same for everybody,
/// kept on the phone for the time without internet.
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
}
