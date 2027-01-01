import '../../../l10n/generated/app_localizations.dart';
import '../domain/authentication_failure.dart';

/// Localized messages never include raw provider or network error details.
String authenticationFailureMessage(
  AuthenticationFailureKind failure,
  AppLocalizations text,
) => switch (failure) {
  AuthenticationFailureKind.invalidCredentials => text.authInvalidCredentials,
  AuthenticationFailureKind.network => text.authNetworkFailure,
  AuthenticationFailureKind.rateLimited => text.authRateLimited,
  AuthenticationFailureKind.sessionExpired => text.authSessionExpired,
  AuthenticationFailureKind.providerUnavailable => text.authProviderUnavailable,
  AuthenticationFailureKind.notSetUp => text.authNotSetUp,
  AuthenticationFailureKind.smsNotSent => text.authSmsNotSent,
  AuthenticationFailureKind.wrongCode => text.authWrongCode,
  AuthenticationFailureKind.wrongEmail => text.signUpEmailWrong,
  AuthenticationFailureKind.emailTaken => text.authEmailTaken,
  AuthenticationFailureKind.weakPassword => text.authWeakPassword,
  AuthenticationFailureKind.emailNotConfirmed => text.authEmailNotConfirmed,
  AuthenticationFailureKind.unexpected => text.authUnexpectedFailure,
};
