import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The signed-in person's emergency contact, kept on the phone so that the
/// family message works without internet. Removed at sign-out.
abstract interface class EmergencyContactStore {
  Future<({String owner, String phone})?> read();
  Future<void> write(String owner, String phone);
  Future<void> clear();
}

final emergencyContactStoreProvider = Provider<EmergencyContactStore>(
  (ref) => const PreferencesEmergencyContactStore(),
);

final class PreferencesEmergencyContactStore implements EmergencyContactStore {
  const PreferencesEmergencyContactStore();
  static const _key = 'haqsathi.emergency_contact.v1';

  @override
  Future<({String owner, String phone})?> read() async {
    final raw = await SharedPreferencesAsync().getString(_key);
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return (owner: data['owner'] as String, phone: data['phone'] as String);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String owner, String phone) => SharedPreferencesAsync()
      .setString(_key, jsonEncode({'owner': owner, 'phone': phone}));

  @override
  Future<void> clear() async => SharedPreferencesAsync().remove(_key);
}
