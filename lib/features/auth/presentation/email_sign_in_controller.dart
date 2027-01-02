import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/supabase_email_sign_in_repository.dart';
import '../domain/authentication_failure.dart';
import '../domain/authentication_repository.dart';
import '../domain/oauth_attempt.dart';
import 'authentication_controller.dart';
import 'sign_in_check.dart';

final emailSignInProvider =
    NotifierProvider.autoDispose<EmailSignInController, EmailSignInState>(
      EmailSignInController.new,
    );

final class EmailSignInState {
  const EmailSignInState({
    this.busy = false,
    this.done = false,
    this.failure,
    this.sentTo,
    this.sentAt,
  });

  final bool busy;

  /// The server accepted the sign-in.
  final bool done;
  final AuthenticationFailureKind? failure;

  /// The address that the last code for a new password went to, and when.
  final String? sentTo;
  final DateTime? sentAt;

  EmailSignInState _now({
    bool busy = false,
    bool done = false,
    AuthenticationFailureKind? failure,
  }) => EmailSignInState(
    busy: busy,
    done: done,
    failure: failure,
    sentTo: sentTo,
    sentAt: sentAt,
  );
}

final class EmailSignInController extends Notifier<EmailSignInState> {
  @override
  EmailSignInState build() => const EmailSignInState();

  /// With [isNew] it makes an account, and with the [code] from an email it
  /// saves the password as a new one first. [name] and [intent] are what was typed
  /// and chosen on the page.
  Future<void> enter(
    String email,
    String password, {
    required bool isNew,
    String? name,
    RegistrationIntent? intent,
    String? code,
  }) => _try(() async {
    await ref
        .read(authenticationControllerProvider.notifier)
        .expect(AuthenticationProvider.email, intent: intent, name: name);
    if (!ref.mounted) return;
    final repository = ref.read(emailSignInRepositoryProvider);
    await (code != null
        ? repository.resetPassword(email, code, password)
        : isNew
        ? repository.signUp(email, password)
        : repository.signIn(email, password));
    if (ref.mounted) state = state._now(done: true);
  });

  /// Sends a code for a new password to [email].
  Future<void> sendCode(String email) => _try(() async {
    await ref.read(emailSignInRepositoryProvider).sendResetCode(email);
    if (!ref.mounted) return;
    state = EmailSignInState(
      sentTo: email,
      sentAt: ref.read(oauthClockProvider)(),
    );
  });

  Future<void> _try(Future<void> Function() ask) async {
    if (state.busy || state.done) return;
    state = state._now(busy: true);
    try {
      final problem = await ref.read(signInCheckProvider)(
        AuthenticationProvider.email,
      );
      if (!ref.mounted) return;
      if (problem != null) throw AuthenticationFailure(problem);
      await ask();
    } catch (error) {
      if (!ref.mounted) return;
      state = state._now(failure: safeAuthenticationFailure(error).kind);
    }
  }

  /// Something was typed: the message about it goes.
  void forgetFailure() {
    if (state.failure != null) state = state._now();
  }
}
