import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/supabase_phone_sign_in_repository.dart';
import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';
import '../domain/mobile_number.dart';
import '../domain/oauth_attempt.dart';
import 'authentication_controller.dart';
import 'sign_in_check.dart';

final phoneSignInProvider =
    NotifierProvider.autoDispose<PhoneSignInController, PhoneSignInState>(
      PhoneSignInController.new,
    );

/// How long the next code has to wait after the one of [sentAt].
Duration waitForCode(DateTime? sentAt, DateTime now) {
  if (sentAt == null) return Duration.zero;
  const pause = Duration(seconds: 60);
  final left = pause - now.difference(sentAt);
  if (left.isNegative) return Duration.zero;
  // The clock of the phone may have been put back.
  return left > pause ? pause : left;
}

enum PhoneSignInStep { sending, checking }

/// How far the sign-in with a code by SMS is.
final class PhoneSignInState {
  const PhoneSignInState({
    this.sentTo,
    this.sentAt,
    this.step,
    this.failure,
    this.verified = false,
  });

  /// The number that the last code went to, and when.
  final MobileNumber? sentTo;
  final DateTime? sentAt;

  /// What the app waits for.
  final PhoneSignInStep? step;
  final AuthenticationFailureKind? failure;

  /// The code was right.
  final bool verified;

  bool get busy => step != null;

  /// How long the server still refuses another code for this number.
  Duration waitAt(DateTime now) => waitForCode(sentAt, now);

  PhoneSignInState _now({
    PhoneSignInStep? step,
    AuthenticationFailureKind? failure,
    bool verified = false,
  }) => PhoneSignInState(
    sentTo: sentTo,
    sentAt: sentAt,
    step: step,
    failure: failure,
    verified: verified,
  );
}

final class PhoneSignInController extends Notifier<PhoneSignInState> {
  @override
  PhoneSignInState build() => const PhoneSignInState();

  Future<void> sendCode(MobileNumber number) async {
    if (state.busy || state.verified) return;
    state = state._now(step: PhoneSignInStep.sending);
    final problem = await ref.read(signInCheckProvider)(
      AuthenticationProvider.phone,
    );
    if (!ref.mounted) return;
    if (problem != null) {
      state = state._now(failure: problem);
      return;
    }
    try {
      await ref.read(phoneSignInRepositoryProvider).sendCode(number);
      if (!ref.mounted) return;
      state = PhoneSignInState(
        sentTo: number,
        sentAt: ref.read(oauthClockProvider)(),
      );
    } catch (error) {
      _failed(error);
    }
  }

  /// [name] and [intent] are what was typed and chosen on the page.
  Future<void> signIn(
    MobileNumber number,
    String code, {
    String? name,
    RegistrationIntent? intent,
  }) async {
    if (state.busy || state.verified) return;
    state = state._now(step: PhoneSignInStep.checking);
    try {
      await ref
          .read(authenticationControllerProvider.notifier)
          .expect(AuthenticationProvider.phone, intent: intent, name: name);
      if (!ref.mounted) return;
      await ref.read(phoneSignInRepositoryProvider).signIn(number, code);
      if (ref.mounted) state = state._now(verified: true);
    } catch (error) {
      _failed(error);
    }
  }

  /// Something was typed: the message about it goes.
  void forgetFailure() {
    if (state.failure != null) state = state._now();
  }

  void _failed(Object error) {
    if (!ref.mounted) return;
    state = state._now(failure: safeAuthenticationFailure(error).kind);
  }
}
