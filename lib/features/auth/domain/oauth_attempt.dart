/// A local user choice, never a role or an authorization grant.
enum RegistrationIntent { citizen, lawyer }

/// A sign-in that was started on this phone: what was chosen, and, once it
/// came back, who it was.
final class OAuthAttempt {
  const OAuthAttempt({
    required this.startedAt,
    required this.provider,
    this.intent,
    this.userId,
    this.name,
  });

  final DateTime startedAt;
  final String provider;
  final RegistrationIntent? intent;
  final String? userId;

  /// Typed on the sign-up page, for the profile. It is only kept in memory:
  /// after a restart the app asks for it.
  final String? name;

  bool validAt(DateTime now) {
    final age = now.toUtc().difference(startedAt.toUtc());
    return !age.isNegative && age < const Duration(minutes: 30);
  }

  OAuthAttempt bind(String id) => OAuthAttempt(
    startedAt: startedAt,
    provider: provider,
    intent: intent,
    userId: id,
    name: name,
  );
}

abstract interface class OAuthAttemptStore {
  Future<OAuthAttempt?> read();
  Future<void> write(OAuthAttempt attempt);
  Future<void> clear();
}
