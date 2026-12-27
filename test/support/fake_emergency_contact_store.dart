import 'package:haqsathi/features/emergency/data/emergency_contact_store.dart';

final class FakeEmergencyContactStore implements EmergencyContactStore {
  ({String owner, String phone})? value;

  @override
  Future<({String owner, String phone})?> read() async => value;

  @override
  Future<void> write(String owner, String phone) async =>
      value = (owner: owner, phone: phone);

  @override
  Future<void> clear() async => value = null;
}
