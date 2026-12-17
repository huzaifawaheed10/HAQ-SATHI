import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/oauth_attempt.dart';

final oauthAttemptStoreProvider = Provider<OAuthAttemptStore>(
  (ref) => PreferencesOAuthAttemptStore(SharedPreferencesAsync()),
);

/// Only an ephemeral local hint and flow lock are stored. No tokens or roles.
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
      final abandoned = data['abandoned'];
      final released = data['released'];
      final uncertain = data['uncertain'];
      final userId = data['userId'];
      final choice = data['intent'];
      if ((provider != 'google' &&
              provider != 'facebook' &&
              !(provider == 'unknown' && abandoned == true)) ||
          abandoned is! bool ||
          released is! bool ||
          uncertain is! bool ||
          (released && !abandoned) ||
          (userId != null && (userId is! String || userId.isEmpty)) ||
          (choice != null && choice != 'citizen' && choice != 'lawyer') ||
          (abandoned && (choice != null || userId != null))) {
        throw const FormatException();
      }
      return OAuthAttempt(
        startedAt: startedAt,
        provider: provider as String,
        abandoned: abandoned,
        released: released,
        uncertain: uncertain,
        userId: userId as String?,
        intent: choice == null
            ? null
            : RegistrationIntent.values.byName(choice as String),
      );
    } on FormatException {
      return _recoverInvalidRecord();
    } on TypeError {
      return _recoverInvalidRecord();
    }
  }

  Future<OAuthAttempt> _recoverInvalidRecord() async {
    // The old browser state is unknowable: forget the choice but retain a
    // conservative lock until the user confirms that browser was closed.
    final marker = OAuthAttempt(
      startedAt: DateTime.now().toUtc(),
      provider: 'unknown',
      abandoned: true,
    );
    await write(marker);
    return marker;
  }

  @override
  Future<void> write(OAuthAttempt attempt) => preferences.setString(
    _key,
    jsonEncode({
      'startedAt': attempt.startedAt.toUtc().toIso8601String(),
      'provider': attempt.provider,
      'intent': attempt.intent?.name,
      'abandoned': attempt.abandoned,
      'released': attempt.released,
      'uncertain': attempt.uncertain,
      'userId': attempt.userId,
    }),
  );

  @override
  Future<void> clear() => preferences.remove(_key);
}
