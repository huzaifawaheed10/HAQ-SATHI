import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main` after the store is opened.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override with the opened store'),
);

@immutable
class AppSettings {
  const AppSettings({
    this.locale,
    this.themeMode = ThemeMode.light,
    this.largeText = false,
    this.city,
    this.emergencyContact,
    this.registerAsLawyer = false,
    this.enteredAsGuest = false,
  });

  /// Null follows the phone's language.
  final Locale? locale;
  final ThemeMode themeMode;
  final bool largeText;
  final String? city;

  /// Kept on the phone so the family alert works without internet.
  final String? emergencyContact;
  final bool registerAsLawyer;
  final bool enteredAsGuest;
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  SharedPreferences get _store => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() => _read(ref.watch(sharedPreferencesProvider));

  static AppSettings _read(SharedPreferences store) => AppSettings(
    locale: switch (store.getString('locale')) {
      final code? => Locale(code),
      null => null,
    },
    themeMode:
        ThemeMode.values.asNameMap()[store.getString('theme')] ??
        ThemeMode.light,
    largeText: store.getBool('large_text') ?? false,
    city: store.getString('city'),
    emergencyContact: store.getString('emergency_contact'),
    registerAsLawyer: store.getBool('register_as_lawyer') ?? false,
    enteredAsGuest: store.getBool('guest') ?? false,
  );

  Future<void> _save(String key, Object? value) async {
    switch (value) {
      case null:
        await _store.remove(key);
      case final String text:
        await _store.setString(key, text);
      case final bool flag:
        await _store.setBool(key, flag);
      default:
        throw ArgumentError.value(value, key);
    }
    state = _read(_store);
  }

  Future<void> setLocale(String code) => _save('locale', code);
  Future<void> setDarkMode(bool dark) =>
      _save('theme', (dark ? ThemeMode.dark : ThemeMode.light).name);
  Future<void> setLargeText(bool value) => _save('large_text', value);
  Future<void> setCity(String? value) => _save('city', value);
  Future<void> setEmergencyContact(String? value) =>
      _save('emergency_contact', (value ?? '').isEmpty ? null : value);
  Future<void> setRegisterAsLawyer(bool value) =>
      _save('register_as_lawyer', value);
  Future<void> setGuest(bool value) => _save('guest', value);

  /// Removes personal values on sign-out; display choices stay.
  Future<void> clearPersonal() async {
    for (final key in const [
      'city',
      'emergency_contact',
      'register_as_lawyer',
      'guest',
    ]) {
      await _store.remove(key);
    }
    state = _read(_store);
  }
}
