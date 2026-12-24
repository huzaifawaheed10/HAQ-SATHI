// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get deleteQuestionHistory => 'Delete question history';

  @override
  String get deleteQuestionHistoryConfirmation =>
      'Delete your saved questions? Consultation requests and shared cases will not be deleted. This cannot be undone.';

  @override
  String get questionHistoryDeleted =>
      'Saved questions were deleted. Questions added during deletion may remain.';

  @override
  String get questionHistoryUnconfirmed =>
      'Deletion could not be confirmed. Your history may already be empty, or access may have changed. Please check your account and try again.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsTextSize => 'Text size';

  @override
  String get settingsTextNormal => 'Normal';

  @override
  String get settingsTextLarge => 'Large';

  @override
  String get settingsDarkMode => 'Dark mode';

  @override
  String get localCityTitle => 'City location preview';

  @override
  String get localCityNotice =>
      'Local preview only. Four source-checked cities are provisional; distance is unavailable and this does not change your search.';

  @override
  String get localCityInput => 'Exact city name (English or Urdu)';

  @override
  String get localCityCheck => 'Check city locally';

  @override
  String get localCityLoading => 'Checking…';

  @override
  String get localCityUnavailable =>
      'No provisional city match is available. Distance remains unavailable.';

  @override
  String get localCityError =>
      'The local city reference could not be opened. Try again; distance remains unavailable.';

  @override
  String get localCityAmbiguous =>
      'This name matches more than one place. Select the provisional city explicitly.';

  @override
  String get localCitySelected =>
      'Provisional city selected for this preview. Distance is unavailable.';

  @override
  String get localCityAttribution =>
      'City data: GeoNames (geonames.org), CC BY 4.0 (creativecommons.org/licenses/by/4.0/). Modified: selected Pakistani places and aliases; approximate and not independently verified.';

  @override
  String get directoryExperienceFilter => 'Work experience';

  @override
  String get directoryExperienceUnderOne => 'Under 1 year';

  @override
  String get directoryExperienceOneToFour => '1–4 years';

  @override
  String get directoryExperienceFiveToNine => '5–9 years';

  @override
  String get directoryExperienceTenToFourteen => '10–14 years';

  @override
  String get directoryExperienceFifteenToNineteen => '15–19 years';

  @override
  String get directoryExperienceTwentyPlus => '20+ years';

  @override
  String get directoryPashto => 'Pashto';

  @override
  String get directoryFreeOnly => 'Free cases only';

  @override
  String get portfolioExperienceLabel => 'Experience';

  @override
  String portfolioYearsValue(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String get portfolioConsultationLabel => 'Consultation';

  @override
  String portfolioFeeValue(String amount) {
    return 'Rs. $amount';
  }

  @override
  String get directoryFilterTitle => 'Filter by';

  @override
  String get directoryFilterApply => 'Apply filters';

  @override
  String get citizenNavRights => 'Rights';

  @override
  String get citizenNavEmergency => 'Emergency';

  @override
  String get citizenNavLawyers => 'Lawyers';

  @override
  String get citizenNavHistory => 'History';

  @override
  String get portfolioOpen => 'Profile';

  @override
  String get portfolioTitle => 'Advocate Profile';

  @override
  String get portfolioVerified => 'Verified';

  @override
  String get portfolioAvailable => 'Available';

  @override
  String get portfolioNotAvailable => 'Not accepting requests';

  @override
  String get portfolioLoading => 'Loading lawyer profile…';

  @override
  String get portfolioError =>
      'The lawyer profile could not be loaded. Try again.';

  @override
  String get portfolioUnavailable =>
      'This lawyer profile is no longer available.';

  @override
  String get portfolioAbout => 'About';

  @override
  String get portfolioCourtsLanguages => 'Courts and languages';

  @override
  String get portfolioEducation => 'Education';

  @override
  String get portfolioHighlights => 'Case highlights provided by the lawyer';

  @override
  String get portfolioOffice => 'Office';

  @override
  String get portfolioDirections => 'Get directions';

  @override
  String get portfolioDirectionsError =>
      'No map app could open this office pin.';

  @override
  String get portfolioNoPin => 'An office pin has not been shared.';

  @override
  String get portfolioPhonePrivacy =>
      'A phone number is available only after acceptance and the number owner\'s explicit sharing permission.';

  @override
  String get directoryTitle => 'Find a lawyer';

  @override
  String get directorySearch => 'Search by lawyer name';

  @override
  String get directoryCity => 'City (optional)';

  @override
  String get directoryMaximumFee => 'Maximum consultation fee (PKR)';

  @override
  String get directoryInvalidFee => 'Enter a non-negative whole amount in PKR.';

  @override
  String get directoryApply => 'Search';

  @override
  String get directoryReset => 'Reset filters';

  @override
  String get directoryIntro =>
      'No emergency? You can still talk to a lawyer about any legal question.';

  @override
  String get directoryLoading => 'Looking for lawyers…';

  @override
  String get directoryError =>
      'Lawyers could not be loaded. Check your connection and try again.';

  @override
  String get directoryCategories => 'Categories';

  @override
  String get directoryAll => 'All categories';

  @override
  String get directoryAvailable => 'Available lawyers';

  @override
  String get directoryEmpty =>
      'No available lawyers match your search. Try another city or clear the filters.';

  @override
  String get directoryPrevious => 'Previous page';

  @override
  String get directoryNext => 'Next page';

  @override
  String get directoryUnnamed => 'Name not provided';

  @override
  String directoryExperience(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years',
      one: '1 year',
    );
    return 'Experience: $_temp0';
  }

  @override
  String directoryFee(String amount) {
    return 'Consultation fee: PKR $amount';
  }

  @override
  String get directoryProBono => 'Accepts free cases';

  @override
  String get directoryLanguages => 'Languages';

  @override
  String get directoryEnglish => 'English';

  @override
  String get directoryUrdu => 'Urdu';

  @override
  String get adminReviewTitle => 'Lawyer verification';

  @override
  String get adminReviewLoading => 'Loading applications…';

  @override
  String get adminReviewError =>
      'Applications could not be loaded. Check your access and try again.';

  @override
  String get adminReviewUncertain =>
      'The decision could not be confirmed. Refresh the queue before trying again.';

  @override
  String get adminReviewEmpty => 'No applications are waiting for review.';

  @override
  String get adminReviewUnnamed => 'Name not provided';

  @override
  String get adminReviewNameMissing =>
      'Without a name this application cannot be approved. Reject it with a reason, so that the applicant can add the name.';

  @override
  String get adminReviewSubmitted => 'Submitted';

  @override
  String get adminReviewCity => 'City';

  @override
  String get adminReviewApprove => 'Approve and publish profile';

  @override
  String get adminReviewReject => 'Reject with reason';

  @override
  String get adminReviewReason => 'Reason for rejection';

  @override
  String get adminReviewConfirm =>
      'Confirm that you have independently verified the submitted license. Approval publishes the profile.';

  @override
  String adminApplicationsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count applications pending',
      one: '1 application pending',
    );
    return '$_temp0';
  }

  @override
  String get lawyerApplicationTitle => 'Lawyer application';

  @override
  String get applicationIntro =>
      'Submit your full name, license number and bar council for administrator review. You remain a Citizen until approved.';

  @override
  String get applicationName => 'Full name';

  @override
  String get applicationNameNote =>
      'You cannot change this name during review or after approval.';

  @override
  String get applicationNameRequired =>
      'Enter your full name in letters, on one line and with at most 120 characters.';

  @override
  String get applicationLicense => 'Submitted license number';

  @override
  String get applicationCouncil => 'Bar council';

  @override
  String get applicationRequired =>
      'Enter a value on one line within the allowed length.';

  @override
  String get applicationSend => 'Submit application';

  @override
  String get applicationResubmit => 'Resubmit application';

  @override
  String get applicationLoading => 'Loading your application…';

  @override
  String get applicationSaving => 'Submitting your application…';

  @override
  String get applicationFailed =>
      'We could not load your application. Check your connection and try again.';

  @override
  String get applicationUncertain =>
      'We could not confirm submission. Check your application status before trying again.';

  @override
  String get applicationReason => 'Reason for rejection';

  @override
  String get applicationStatusPending =>
      'Your application is pending administrator review.';

  @override
  String get applicationStatusRejected =>
      'Your application was rejected. Correct your details before resubmitting.';

  @override
  String get myProfile => 'My Profile';

  @override
  String get profileTitle => 'Profile & Settings';

  @override
  String get profileSignedInGoogle => 'Signed in with Google';

  @override
  String get profileSignedInFacebook => 'Signed in with Facebook';

  @override
  String get profileFamilyAlert => 'Family Alert';

  @override
  String get profilePhoneHelper =>
      'A lawyer can see it only after accepting your request, and only if you share it.';

  @override
  String get profileStorageNote =>
      'Stored: your profile, requests and reports. Not stored: your questions and your location.';

  @override
  String get profileArticleCountNote =>
      'We count how often an article is opened, without your name or your question.';

  @override
  String get profileGoogle => 'Google account';

  @override
  String get profileFacebook => 'Facebook account';

  @override
  String get profileName => 'Name';

  @override
  String get profilePhone => 'Phone number';

  @override
  String get profileCity => 'My city';

  @override
  String get profileEmergency => 'Emergency contact number';

  @override
  String get profilePrivacy =>
      'A lawyer can see your current phone number, including changes, only after accepting your request and with your permission. Your emergency contact number stays private.';

  @override
  String get profileOptional =>
      'All fields are optional. Clear a field to remove its value.';

  @override
  String get profileTextError => 'Use up to 120 characters on one line.';

  @override
  String get profilePhoneError =>
      'Use at least 3 digits and up to 32 characters. You can include a leading +, spaces, dashes and parentheses.';

  @override
  String get profileLoading => 'Loading your profile…';

  @override
  String get profileLoadFailure =>
      'We couldn’t load your profile. Please try again.';

  @override
  String get profileAccessFailure =>
      'We couldn’t confirm access to your profile. Check your account and consent before trying again.';

  @override
  String get profileSave => 'Save Profile';

  @override
  String get profileSaving => 'Saving profile…';

  @override
  String get profileSaved => 'Profile saved.';

  @override
  String get profileDetailsFailure =>
      'We couldn’t confirm your profile changes. Check your connection and try again.';

  @override
  String get profileContactsFailure =>
      'We couldn’t confirm your phone changes. Check your connection and try again.';

  @override
  String get profilePartial =>
      'Name and city saved. We couldn’t confirm your phone changes.';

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
      'Your existing account and application status determine your access. Administrator approval is required; nothing is submitted here. Open the separate lawyer application to apply.';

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
      'Lawyer application: Rejected; open your application to correct and resubmit.';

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
