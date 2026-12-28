import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/supabase_consent_repository.dart';
import '../data/supabase_terms_repository.dart';
import 'account_resolution_controller.dart';

enum ConsentAction { idle, submitting, failure }

final consentControllerProvider =
    NotifierProvider<ConsentController, ConsentAction>(ConsentController.new);

final class ConsentController extends Notifier<ConsentAction> {
  int _generation = 0;
  String? _pendingUser;
  String? _pendingVersion;

  @override
  ConsentAction build() {
    ref.listen(accountResolutionProvider, (_, next) {
      if (state == ConsentAction.submitting && !_sameAccount(next)) {
        _generation++;
        state = ConsentAction.idle;
      }
    });
    ref.onDispose(() => _generation++);
    return ConsentAction.idle;
  }

  bool _sameAccount(AccountResolutionState state) =>
      state is AccountReady &&
      state.userId == _pendingUser &&
      state.account.isActive &&
      state.account.requiredConsentVersion == _pendingVersion &&
      !hasReviewedCurrentConsent(state.account);

  Future<void> accept() async {
    if (state == ConsentAction.submitting) return;
    final account = ref.read(accountResolutionProvider);
    final auth = ref.read(authenticationControllerProvider);
    if (account is! AccountReady ||
        auth is! AuthenticationAuthenticated ||
        auth.identity.userId != account.userId ||
        !account.account.isActive ||
        hasReviewedCurrentConsent(account.account) ||
        account.account.requiredConsentVersion !=
            reviewedDevelopmentConsentVersion) {
      return;
    }
    _pendingUser = account.userId;
    _pendingVersion = account.account.requiredConsentVersion;
    final generation = ++_generation;
    state = ConsentAction.submitting;
    try {
      // Only what is still missing is recorded.
      if (!account.account.hasCurrentConsent) {
        await ref.read(consentRepositoryProvider).accept(_pendingVersion!);
      }
      if (!account.account.hasAcceptedTerms &&
          ref.mounted &&
          generation == _generation) {
        await ref.read(termsRepositoryProvider).accept(reviewedTermsVersion);
      }
      if (!ref.mounted ||
          generation != _generation ||
          !_sameAccount(ref.read(accountResolutionProvider))) {
        return;
      }
      state = ConsentAction.idle;
      ref.read(accountResolutionProvider.notifier).retry();
    } catch (_) {
      if (ref.mounted &&
          generation == _generation &&
          _sameAccount(ref.read(accountResolutionProvider))) {
        state = ConsentAction.failure;
      }
    }
  }
}
