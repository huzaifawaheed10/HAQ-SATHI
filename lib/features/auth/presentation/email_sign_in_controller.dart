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
  const EmailSignInState({this.busy = false, this.done = false, this.failure});

  final bool busy;

  /// The server accepted the sign-in.
  final bool done;
  final AuthenticationFailureKind? failure;
}

final class EmailSignInController extends Notifier<EmailSignInState> {
  @override
  EmailSignInState build() => const EmailSignInState();

  /// With [isNew] it makes an account. [name] and [intent] are what was typed
  /// and chosen on the page.
  Future<void> enter(
    String email,
    String password, {
    required bool isNew,
    String? name,
    RegistrationIntent? intent,
  }) async {
    if (state.busy || state.done) return;
    state = const EmailSignInState(busy: true);
    try {
      final problem = await ref.read(signInCheckProvider)(
        AuthenticationProvider.email,
      );
      if (!ref.mounted) return;
      if (problem != null) throw AuthenticationFailure(problem);
      await ref
          .read(authenticationControllerProvider.notifier)
          .expect(AuthenticationProvider.email, intent: intent, name: name);
      if (!ref.mounted) return;
      final repository = ref.read(emailSignInRepositoryProvider);
      await (isNew
          ? repository.signUp(email, password)
          : repository.signIn(email, password));
      if (ref.mounted) state = const EmailSignInState(done: true);
    } catch (error) {
      if (!ref.mounted) return;
      state = EmailSignInState(failure: safeAuthenticationFailure(error).kind);
    }
  }

  /// Something was typed: the message about it goes.
  void forgetFailure() {
    if (state.failure != null) state = const EmailSignInState();
  }
}
