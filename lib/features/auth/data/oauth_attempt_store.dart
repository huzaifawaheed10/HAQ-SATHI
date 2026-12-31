import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/authentication_repository.dart';
import '../domain/oauth_attempt.dart';

final oauthAttemptStoreProvider = Provider<OAuthAttemptStore>(
  (ref) => PreferencesOAuthAttemptStore(SharedPreferencesAsync()),
);

/// Only an ephemeral local hint is stored. No tokens or roles.
final class PreferencesOAuthAttemptStore implements OAuthAttemptStore {
  PreferencesOAuthAttemptStore(this.preferences);
  final SharedPreferencesAsync preferences;
  static const _key = 'haqsathi.oauth_attempt.v1';

  @override
  Future<OAuthAttempt?> read() async {
    final raw = await preferences.getString(_key);
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) throw const FormatException();
      final startedAt = DateTime.parse(data['startedAt'] as String).toUtc();
      final provider = data['provider'];
      final userId = data['userId'];
      final choice = data['intent'];
      // "abandoned" was written by an earlier version of the app, for a try
      // that was given up.
      if (!AuthenticationProvider.values.any((it) => it.name == provider) ||
          data['abandoned'] == true ||
          (userId != null && (userId is! String || userId.isEmpty)) ||
          (choice != null && choice != 'citizen' && choice != 'lawyer')) {
        throw const FormatException();
      }
      return OAuthAttempt(
        startedAt: startedAt,
        provider: provider as String,
        userId: userId as String?,
        intent: choice == null
            ? null
            : RegistrationIntent.values.byName(choice as String),
      );
    } on FormatException {
      await clear();
      return null;
    } on TypeError {
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(OAuthAttempt attempt) => preferences.setString(
    _key,
    jsonEncode({
      'startedAt': attempt.startedAt.toUtc().toIso8601String(),
      'provider': attempt.provider,
      'intent': attempt.intent?.name,
      'userId': attempt.userId,
    }),
  );

  @override
  Future<void> clear() => preferences.remove(_key);
}
