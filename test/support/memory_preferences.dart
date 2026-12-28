import 'package:shared_preferences/shared_preferences.dart';

/// Settings that live only as long as the test.
class MemoryPreferences implements SharedPreferencesAsync {
  final values = <String, String>{};
  final _failing = <bool>[false];
  bool get fail => _failing.single;
  set fail(bool value) => _failing[0] = value;

  @override
  Future<String?> getString(String key) async {
    if (fail) throw StateError('unavailable');
    return values[key];
  }

  @override
  Future<void> setString(String key, String value) async {
    if (fail) throw StateError('unavailable');
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    if (fail) throw StateError('unavailable');
    values.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
