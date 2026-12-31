import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/oauth_attempt.dart';

import '../../support/memory_preferences.dart';

void main() {
  late MemoryPreferences preferences;
  late PreferencesOAuthAttemptStore store;

  setUp(() {
    preferences = MemoryPreferences();
    store = PreferencesOAuthAttemptStore(preferences);
  });

  for (final way in AuthenticationProvider.values) {
    test('keeps a sign-in by ${way.name}', () async {
      final started = DateTime.utc(2026, 12, 30, 12);
      await store.write(
        OAuthAttempt(
          startedAt: started,
          provider: way.name,
          intent: RegistrationIntent.lawyer,
        ),
      );
      final kept = await store.read();
      expect(kept?.provider, way.name);
      expect(kept?.startedAt, started);
      expect(kept?.intent, RegistrationIntent.lawyer);
    });
  }

  test('does not write the typed name down', () async {
    await store.write(
      OAuthAttempt(
        startedAt: DateTime.utc(2026, 12, 30, 12),
        provider: 'phone',
        name: 'Synthetic Name',
      ),
    );
    expect(preferences.values.values.single, isNot(contains('Synthetic')));
    expect((await store.read())?.name, isNull);
  });

  test('forgets what it cannot read', () async {
    for (final text in ['no', '{}', '{"provider":"other"}']) {
      preferences.values['haqsathi.oauth_attempt.v1'] = text;
      expect(await store.read(), isNull, reason: text);
      expect(preferences.values, isEmpty, reason: text);
    }
  });
}
