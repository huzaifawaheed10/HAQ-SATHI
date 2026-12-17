// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'HaqSathi';

  @override
  String get bootstrapMissingConfig =>
      'Development configuration is missing. Check the local configuration file and restart the app.';

  @override
  String get bootstrapWrongProject =>
      'The app is not configured for the approved development project. Check the local configuration and restart.';

  @override
  String get bootstrapWrongKey =>
      'The development publishable key is invalid or is not the approved key. Check the local configuration and restart.';

  @override
  String get bootstrapInitFailed =>
      'HaqSathi could not start its development service. Check your connection and try restarting the app.';

  @override
  String get bootstrapUnsupportedBuild =>
      'This build is not configured for release. Use the development build.';

  @override
  String get authInvalidCredentials =>
      'Unable to sign in. Check your details and try again.';

  @override
  String get authNetworkFailure =>
      'Connection unavailable. Check your connection and try again.';

  @override
  String get authRateLimited => 'Too many attempts. Please wait and try again.';

  @override
  String get authSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get authProviderUnavailable =>
      'The sign-in provider could not be opened. Please try again.';

  @override
  String get authUnexpectedFailure => 'Unable to continue. Please try again.';

  @override
  String get getStarted => 'Get started';

  @override
  String get signInTitle => 'Welcome to HaqSathi';

  @override
  String get signInDescription =>
      'Continue with Google or Facebook. If you do not have an account, a Citizen account may be created. Your account access is checked after sign-in.';

  @override
  String get registrationMode => 'Create account';

  @override
  String get signInMode => 'Sign in';

  @override
  String get chooseRegistration => 'Choose how you want to join';

  @override
  String get citizenChoice => 'Citizen';

  @override
  String get lawyerChoice => 'Lawyer';

  @override
  String get citizenChoiceHelp =>
      'Find legal information and connect with lawyers.';

  @override
  String get lawyerChoiceHelp => 'Express interest in applying as a lawyer.';

  @override
  String get abandonedProvider =>
      'Your choice has been cleared. The browser may still be open. Close it before starting another sign-in. A late return may require you to choose again.';

  @override
  String get browserClosed => 'I have closed the browser';

  @override
  String get chooseAgain =>
      'The return could not be matched safely to your latest choice. Please choose again for this account.';

  @override
  String get chooseRegistrationAgain => 'Choose registration interest';

  @override
  String get confirmRegistration => 'Confirm your choice';

  @override
  String get confirmCitizen => 'You chose to join as a citizen.';

  @override
  String get confirmLawyer => 'You chose to apply as a lawyer.';

  @override
  String get registrationAuthority =>
      'Your existing account and application status determine your access. The separate lawyer application form is not yet available. Administrator approval is required; nothing is submitted here.';

  @override
  String get serverCitizen => 'Current account: Citizen';

  @override
  String get serverLawyer => 'Current account: Lawyer';

  @override
  String get serverAdmin => 'Current account: Administrator';

  @override
  String get applicationPending => 'Lawyer application: Pending review';

  @override
  String get applicationRejected =>
      'Lawyer application: Rejected; correction and resubmission require the future application form.';

  @override
  String get confirmChoice => 'Confirm and continue';

  @override
  String get discardChoice => 'Discard choice';

  @override
  String get signInGoogle => 'Continue with Google';

  @override
  String get signInFacebook => 'Continue with Facebook';

  @override
  String get openingProvider => 'Opening sign-in…';

  @override
  String get waitingProvider =>
      'Complete sign-in in your browser, then return to HaqSathi. If you cancelled, return here to try again.';

  @override
  String get returnToSignIn => 'Return to sign in';

  @override
  String get retry => 'Try again';

  @override
  String get signOut => 'Sign out';

  @override
  String get checkingAccount => 'Checking your account…';

  @override
  String get accountError =>
      'We could not check your account. Check your connection and try again.';

  @override
  String get accountRestricted =>
      'This account cannot access its workspace right now.';

  @override
  String get accountInactive =>
      'This account is inactive. Sign out or try again later.';

  @override
  String get lawyerSuspended =>
      'This lawyer account is suspended. Reinstatement requires administrator review.';

  @override
  String get accountReady =>
      'You are signed in. Your workspace is not available yet.';

  @override
  String get consentTitle => 'Privacy & Safety';

  @override
  String get consentEnglishNotice =>
      'This development consent is available in English only. An Urdu version is awaiting review.';

  @override
  String get consentUnavailable =>
      'The required consent version is not available for review in this app. Please try again later.';

  @override
  String get consentAccept => 'Accept and continue';

  @override
  String get consentDecline => 'Decline';

  @override
  String get consentDeclined =>
      'Consent-gated features are unavailable until you accept the current consent.';

  @override
  String get consentReview => 'Review consent';

  @override
  String get consentFailure =>
      'We could not record your consent. Please try again.';

  @override
  String get consentSaving => 'Recording your choice…';
}
