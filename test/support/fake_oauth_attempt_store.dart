import 'package:haqsathi/features/auth/domain/oauth_attempt.dart';

final class FakeOAuthAttemptStore implements OAuthAttemptStore {
  FakeOAuthAttemptStore([this.value]);
  OAuthAttempt? value;
  bool failWrites = false;

  @override
  Future<OAuthAttempt?> read() async => value;

  @override
  Future<void> write(OAuthAttempt attempt) async {
    if (failWrites) throw StateError('synthetic storage failure');
    value = attempt;
  }

  @override
  Future<void> clear() async => value = null;
}
