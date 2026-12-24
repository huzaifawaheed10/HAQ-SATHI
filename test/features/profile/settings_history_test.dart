import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/locale/app_locale_controller.dart';
import 'package:haqsathi/app/settings/preference_store.dart';
import 'package:haqsathi/app/theme/app_text_size_controller.dart';
import 'package:haqsathi/app/theme/app_theme_mode_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryPreferences implements SharedPreferencesAsync {
  final values = <String, String>{};
  final failures = <bool>[false];
  bool get fail => failures.single;
  set fail(bool value) => failures[0] = value;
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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'preferences restore after restart and fall back when storage fails',
    () async {
      final memory = MemoryPreferences();
      ProviderContainer create() => ProviderContainer.test(
        overrides: [
          preferenceStoreProvider.overrideWithValue(PreferenceStore(memory)),
        ],
      );
      var container = create();
      container.read(appLocaleProvider);
      container.read(appThemeModeProvider);
      container.read(appLargeTextProvider);
      container.read(appLocaleProvider.notifier).select('ur');
      container.read(appThemeModeProvider.notifier).selectDark(true);
      container.read(appLargeTextProvider.notifier).select(true);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      container.dispose();
      container = create();
      container.read(appLocaleProvider);
      container.read(appThemeModeProvider);
      container.read(appLargeTextProvider);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(container.read(appLocaleProvider)?.languageCode, 'ur');
      expect(container.read(appThemeModeProvider), ThemeMode.dark);
      expect(container.read(appLargeTextProvider), isTrue);
      container.dispose();
      memory.fail = true;
      container = create();
      expect(container.read(appLocaleProvider), isNull);
      expect(container.read(appThemeModeProvider), ThemeMode.system);
      expect(container.read(appLargeTextProvider), isFalse);
      container.read(appLocaleProvider.notifier).select('en');
      container.read(appThemeModeProvider.notifier).selectDark(false);
      container.read(appLargeTextProvider.notifier).select(true);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(container.read(appLocaleProvider)?.languageCode, 'en');
      expect(container.read(appThemeModeProvider), ThemeMode.light);
      expect(container.read(appLargeTextProvider), isTrue);
    },
  );
}
