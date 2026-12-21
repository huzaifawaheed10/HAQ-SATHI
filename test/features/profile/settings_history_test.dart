import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/locale/app_locale_controller.dart';
import 'package:haqsathi/app/settings/preference_store.dart';
import 'package:haqsathi/app/theme/app_text_size_controller.dart';
import 'package:haqsathi/app/theme/app_theme_mode_controller.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/profile/data/question_history_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';
import '../../support/account_home.dart';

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

class FakeHistory implements QuestionHistoryRepository {
  final owners = <String>[];
  int count = 0;
  bool fail = false;
  @override
  Future<int> deleteForCitizen(String userId) async {
    owners.add(userId);
    if (fail) throw StateError('unavailable');
    return count;
  }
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

  testWidgets(
    'confirmation scopes deletion to the current citizen and reports uncertain outcomes',
    (tester) async {
      final auth = FakeCitizenSession();
      final history = FakeHistory();
      final container = ProviderContainer.test(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          citizenProfileRepositoryProvider.overrideWithValue(FakeProfiles()),
          questionHistoryRepositoryProvider.overrideWithValue(history),
          preferenceStoreProvider.overrideWithValue(
            PreferenceStore(MemoryPreferences()),
          ),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const HaqSathiApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openAccountHome(tester);
      await tester.tap(find.text('My Profile'));
      await tester.pumpAndSettle();
      Future<void> open() async {
        final button = find.text('Delete question history');
        // The page now has a fixed bottom bar, so scroll the list until the
        // button is clear of it before tapping.
        await tester.dragUntilVisible(
          button,
          find.byType(ListView).first,
          const Offset(0, -120),
        );
        await tester.pump();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await open();
      expect(
        find.textContaining(
          'Consultation requests and shared cases will not be deleted',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(history.owners, isEmpty);
      await open();
      await tester.tap(find.text('Delete question history').last);
      await tester.pumpAndSettle();
      expect(history.owners, ['first']);
      expect(
        find.textContaining('Deletion could not be confirmed'),
        findsOneWidget,
      );
      history.fail = true;
      await open();
      await tester.tap(find.text('Delete question history').last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Deletion could not be confirmed'),
        findsOneWidget,
      );
      history.fail = false;
      history.count = 1;
      await open();
      await tester.tap(find.text('Delete question history').last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Saved questions were deleted'),
        findsOneWidget,
      );
      expect(history.owners, ['first', 'first', 'first']);
      auth.switchTo('second');
      await tester.pumpAndSettle();
      // The profile stays open for the new owner under its own heading.
      expect(find.text('Profile & Settings'), findsOneWidget);
      await open();
      await tester.tap(find.text('Delete question history').last);
      await tester.pumpAndSettle();
      expect(history.owners.last, 'second');
      await auth.events.close();
    },
  );
}
