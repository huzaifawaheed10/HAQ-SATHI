import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/connectivity/connectivity_status.dart';
import '../data/supabase_sign_in_ways_repository.dart';
import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';

/// The ways to sign in that the owner has switched on.
final signInWaysProvider =
    FutureProvider.autoDispose<Set<AuthenticationProvider>>(
      (ref) => ref.watch(signInWaysRepositoryProvider).switchedOn(),
      // Whoever presses a button asks again.
      retry: (_, _) => null,
    );

final signInCheckProvider = Provider(SignInCheck.new);

/// Finds out before a try what stands in its way, so that no page opens that
/// could only show an error.
final class SignInCheck {
  const SignInCheck(this._ref);
  final Ref _ref;

  /// Null when nothing does.
  Future<AuthenticationFailureKind?> call(AuthenticationProvider way) async {
    if (!await _online()) return AuthenticationFailureKind.network;
    // It was the only way from the start.
    if (way == AuthenticationProvider.google) return null;
    final ways = await _ways();
    if (ways == null) {
      // The server says itself what is wrong with a phone number or an email. For Facebook
      // it could only do so on its own page.
      return way == AuthenticationProvider.facebook
          ? AuthenticationFailureKind.network
          : null;
    }
    return ways.contains(way) ? null : AuthenticationFailureKind.notSetUp;
  }

  Future<bool> _online() async {
    try {
      return await _ref.read(connectivityRepositoryProvider).isOnline();
    } catch (_) {
      // Not knowing is no reason to stop.
      return true;
    }
  }

  Future<Set<AuthenticationProvider>?> _ways() async {
    if (_ref.read(signInWaysProvider).hasError) {
      _ref.invalidate(signInWaysProvider);
    }
    try {
      return await _ref.read(signInWaysProvider.future);
    } catch (_) {
      return null;
    }
  }
}
