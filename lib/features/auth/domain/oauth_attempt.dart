/// A local user choice, never a role or an authorization grant.
enum RegistrationIntent { citizen, lawyer }

final class OAuthAttempt {
  const OAuthAttempt({
    required this.startedAt,
    required this.provider,
    this.intent,
    this.abandoned = false,
    this.released = false,
    this.uncertain = false,
    this.userId,
  });

  final DateTime startedAt;
  final String provider;
  final RegistrationIntent? intent;
  final bool abandoned;
  final bool released;
  final bool uncertain;
  final String? userId;

  bool validAt(DateTime now) {
    final age = now.toUtc().difference(startedAt.toUtc());
    return !age.isNegative && age < const Duration(minutes: 30);
  }

  OAuthAttempt abandon() =>
      OAuthAttempt(startedAt: startedAt, provider: provider, abandoned: true);

  OAuthAttempt release() => OAuthAttempt(
    startedAt: startedAt,
    provider: provider,
    abandoned: true,
    released: true,
  );

  OAuthAttempt bind(String id) => OAuthAttempt(
    startedAt: startedAt,
    provider: provider,
    intent: intent,
    uncertain: uncertain,
    userId: id,
  );

  OAuthAttempt requireNewChoice(String id) => OAuthAttempt(
    startedAt: startedAt,
    provider: provider,
    uncertain: true,
    userId: id,
  );
}

abstract interface class OAuthAttemptStore {
  Future<OAuthAttempt?> read();
  Future<void> write(OAuthAttempt attempt);
  Future<void> clear();
}
