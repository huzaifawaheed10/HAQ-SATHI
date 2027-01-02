// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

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
  String get directoryExperienceFilter => 'Work experience';

  @override
  String get directoryExperienceUnderOne => 'Under 1 year';

  @override
  String get directoryExperienceOneToFour => '1 to 5 years';

  @override
  String get directoryExperienceFiveToNine => '5 to 10 years';

  @override
  String get directoryExperienceTenToFourteen => '10 to 15 years';

  @override
  String get directoryExperienceFifteenToNineteen => '15 to 20 years';

  @override
  String get directoryExperienceTwentyPlus => '20 years or more';

  @override
  String get directoryPashto => 'Pashto';

  @override
  String get directoryFreeOnly => 'Free cases only';

  @override
  String get portfolioExperienceLabel => 'Experience';

  @override
  String get portfolioConsultationLabel => 'Consultation';

  @override
  String portfolioFeeValue(String amount) {
    return 'Rs. $amount';
  }

  @override
  String get directoryFilterTitle => 'Filter By';

  @override
  String get directoryFilterApply => 'Apply Filters';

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
  String get portfolioCourtsLanguages => 'Courts & languages';

  @override
  String get portfolioEducation => 'Education';

  @override
  String get portfolioHighlights => 'Case highlights';

  @override
  String get portfolioOffice => 'Office';

  @override
  String get portfolioDirections => 'Get Directions';

  @override
  String get portfolioDirectionsError =>
      'No map app could open this office pin.';

  @override
  String get portfolioPhonePrivacy =>
      'The phone number appears after the lawyer accepts your request and shares it.';

  @override
  String get directoryTitle => 'Find a Lawyer';

  @override
  String get directorySearch => 'Search for a lawyer';

  @override
  String get directoryReset => 'Reset';

  @override
  String get directoryIntro =>
      'No emergency? You can still talk to a lawyer about any legal question, and ask before a problem grows.';

  @override
  String get directoryLoading => 'Finding verified lawyers near you…';

  @override
  String get directoryError =>
      'Lawyers could not be loaded. Check your connection and try again.';

  @override
  String get directoryEmpty =>
      'No lawyers match. Change the filters or the city.';

  @override
  String get directoryUnnamed => 'Name not provided';

  @override
  String get directoryProBono => 'Takes free cases';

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
  String get adminReviewConfirm =>
      'Confirm that you have independently verified the submitted license. Approval publishes the profile.';

  @override
  String get lawyerApplicationTitle => 'Lawyer application';

  @override
  String get applicationIntro =>
      'Give what the administrator needs to check your license. You remain a Citizen until approved.';

  @override
  String get applicationName => 'Full name';

  @override
  String get applicationNameNote =>
      'You cannot change this name during review or after approval.';

  @override
  String get applicationNameRequired =>
      'Enter your full name in letters, on one line and with at most 120 characters.';

  @override
  String get applicationLicense => 'License number';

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
  String get profileSignedInGoogle => 'Signed in with Google';

  @override
  String get profileSignedInFacebook => 'Signed in with Facebook';

  @override
  String get profileName => 'Name';

  @override
  String get profilePhone =>
      'Phone (shared with a lawyer only after they accept)';

  @override
  String get profileCity => 'My city';

  @override
  String get profileEmergency => 'Emergency contact (used by Family Alert)';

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
  String get signInDescription =>
      'Continue with Google. A new account is a citizen account until a lawyer application is approved.';

  @override
  String get citizenChoice => 'Citizen';

  @override
  String get lawyerChoice => 'Lawyer';

  @override
  String get serverCitizen => 'Current account: Citizen';

  @override
  String get openingProvider => 'Opening sign-in…';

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
      'This account cannot be used for lawyer work right now. Sign out, or try again later.';

  @override
  String get accountInactive =>
      'This account is inactive. Sign out or try again later.';

  @override
  String get lawyerSuspended =>
      'This lawyer account is suspended. Only an administrator can open it again.';

  @override
  String get accountReady => 'You are signed in.';

  @override
  String get consentTitle => 'Privacy & Safety';

  @override
  String get consentEnglishNotice =>
      'The privacy text is in English only for now. An Urdu version is waiting for review.';

  @override
  String get consentUnavailable =>
      'This version of the app cannot show the current privacy text. Update the app, then try again.';

  @override
  String get consentFailure =>
      'We could not save your answer. Please try again.';

  @override
  String get consentSaving => 'Saving your answer…';

  @override
  String get askRights => 'Ask Rights';

  @override
  String get emergencyGuide => 'Emergency Guide';

  @override
  String get offlineNotice =>
      'You are offline. Ask Rights and the Emergency Guide work without internet.';

  @override
  String get deleteAccount => 'Delete my account';

  @override
  String get deleteAccountCitizen =>
      'This deletes your account, your profile, your phone numbers, your requests and notices, your saved questions and ratings, an application as a lawyer with its photo, and your record of accepting the privacy text. A lawyer keeps their own record of a case, without a link to your account. Lawyers who accepted your requests are told that your account is not active. Reports you made stay for 2 years without your name. If your account is suspended or someone has blocked you, a mark made from your sign-in stays for 2 years, with the reason for the suspension. It is used only to recognise you if you sign up again.';

  @override
  String get deleteAccountLawyer =>
      'This deletes your account, your public profile with its ratings, your licence details, the photo of your bar card, your voice notes, and your private cases, notes and fees. Clients keep the updates you shared with them, but not the voice notes. People whose requests you accepted are told that you are not available. Reports and admin actions stay for 2 years without your name. If you are suspended, your licence number and the reason stay for 2 years too. If someone has blocked you, a mark made from your sign-in stays for 2 years. It is used only to recognise you if you sign up again.';

  @override
  String get deleteAccountAdmin =>
      'This deletes your account. The record of your admin actions stays for 2 years without your name.';

  @override
  String get deleteAccountContinue => 'Continue';

  @override
  String get deleteAccountFinal => 'This cannot be undone.';

  @override
  String get deleteAccountFinalYes => 'Delete for good';

  @override
  String get deleteAccountKeep => 'Keep my account';

  @override
  String get deleteAccountDone => 'Your account was deleted.';

  @override
  String get deleteAccountLastAdmin =>
      'You are the only admin. Add another admin before you delete your account.';

  @override
  String get deleteAccountNotAvailable =>
      'Deleting is not available yet. Your account was not deleted.';

  @override
  String get deleteAccountUnconfirmed =>
      'We could not confirm that your account was deleted. Check your connection and try again.';

  @override
  String formerSuspension(String date, String council, String reason) {
    return 'A deleted account with this licence number was suspended on $date ($council). Reason: $reason';
  }

  @override
  String get formerSuspensionUnknown =>
      'Earlier suspensions could not be checked.';

  @override
  String get notGovernment =>
      'HaqSathi is not a government app. It gives legal information, not legal advice.';

  @override
  String get officialConstitution => 'Official Constitution (PDF)';

  @override
  String get helplineSources => 'Helpline sources';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get emergencyFamilyMessage =>
      'HaqSathi alert: police have stopped or arrested me. Please check on me and help me reach a lawyer.';

  @override
  String get termsTitle => 'Terms of use';

  @override
  String get termsDraft => 'Draft. Not yet reviewed by a lawyer.';

  @override
  String get block => 'Block';

  @override
  String get blockTitle => 'Block this person?';

  @override
  String get blockWhatItDoes =>
      'Open requests and phone sharing with them end, and neither of you can send the other anything new. Updates already shared stay readable. They are not told. You can unblock in Settings.';

  @override
  String get blockConfirm => 'Block this person';

  @override
  String get blockDone => 'Blocked. You can unblock in Settings.';

  @override
  String get blockFailed =>
      'Could not confirm that they are blocked. Check Blocked people in Settings and try again.';

  @override
  String get blockedPeople => 'Blocked people';

  @override
  String get blockedNobody => 'You have not blocked anyone.';

  @override
  String get blockedNoName => 'A person without a name';

  @override
  String get blockedPeopleError => 'The list could not be loaded. Try again.';

  @override
  String get unblock => 'Unblock';

  @override
  String get unblockFailed =>
      'Could not confirm that they are unblocked. Check the list and try again.';

  @override
  String get reportPerson => 'Report this person';

  @override
  String get reportPersonWho =>
      'An administrator reads the report. The other person does not see it.';

  @override
  String get reportPersonReason => 'What is wrong?';

  @override
  String get reportPersonDetails => 'Details (optional)';

  @override
  String get reportPersonNeedsReason => 'Say what is wrong.';

  @override
  String get reportPersonSend => 'Send report';

  @override
  String get reportPersonSent => 'Report sent to the administrator.';

  @override
  String get reportPersonAlready =>
      'You already reported this person. The administrator has not decided yet.';

  @override
  String get reportPersonRefused =>
      'The report was not accepted. Nothing was sent.';

  @override
  String get reportPersonFailed =>
      'Could not confirm that the report was sent. Try again.';

  @override
  String get citizenReportsTitle => 'Reports about citizens';

  @override
  String get citizenReportsNone => 'No open reports about citizens.';

  @override
  String get citizenReportsError =>
      'These reports could not be loaded. Try again.';

  @override
  String citizenReportedBy(String name) {
    return 'Reported by $name';
  }

  @override
  String citizenSuspendedName(String name) {
    return 'Suspended: $name';
  }

  @override
  String get citizenSuspend => 'Suspend account';

  @override
  String get citizenSuspendConfirm => 'Confirm suspension';

  @override
  String get citizenSuspendWhat =>
      'The account is switched off and phone sharing stops. Requests without an answer are cancelled. Accepted requests and cases stay, and those lawyers are told that the account is not active, not why. The suspended person reads your reason.';

  @override
  String get citizenSuspendWarning =>
      'Do not name the person who reported in your reason.';

  @override
  String get citizenDismiss => 'Dismiss report';

  @override
  String get citizenConfirm => 'Confirm';

  @override
  String get citizenReinstate => 'Reinstate account';

  @override
  String get citizenReinstateConfirm => 'Reinstate';

  @override
  String get citizenReason => 'Reason';

  @override
  String get citizenReasonNeeded => 'Write a reason.';

  @override
  String get citizenActionFailed =>
      'Could not confirm that it was done. Check the list before trying again.';

  @override
  String get refusedBlocked =>
      'This cannot be sent or shared between you and this person.';

  @override
  String get refusedTerms =>
      'Accept the terms of use first. Sign out and in again to see them.';

  @override
  String get refusedLimit => 'You have reached the limit. Try again tomorrow.';

  @override
  String get profileNameLocked =>
      'Not saved. Your name cannot be changed after a licence application. Put your name back and save again.';

  @override
  String get lawyerGone => 'This lawyer is not available in HaqSathi now.';

  @override
  String get lawyerGoneEnd =>
      'You can end this request and ask another lawyer.';

  @override
  String get personGone => 'This person\'s account is not active now.';

  @override
  String get goneEndWhat => 'This cannot be undone.';

  @override
  String get goneEndFailed =>
      'Could not confirm whether the request has ended. Pull down to check.';

  @override
  String get noticeLawyerGone =>
      'A lawyer who accepted your request is not available in HaqSathi now.';

  @override
  String get noticePersonGone =>
      'The account of a person whose request you accepted is not active now.';

  @override
  String get blockNobody => 'There is nobody to block here now.';

  @override
  String get goneEndKeeps => 'Updates that were shared with you stay readable.';

  @override
  String get adminChoice => 'Admin';

  @override
  String get alreadySignIn => 'Already registered? [Sign in]';

  @override
  String get agreeByContinuing =>
      'By continuing you agree to\nthe [terms] and [privacy policy].';

  @override
  String get consentStep => '2 / 2';

  @override
  String get consentInfoTitle => 'Legal Information Only';

  @override
  String get consentInfoBody =>
      'Articles of the Constitution and short summaries, not court rulings.';

  @override
  String get consentLawyersTitle => 'Bar-Verified Advocates';

  @override
  String get consentLawyersBody =>
      'Every license checked before appearing in search.';

  @override
  String get consentLocationTitle => 'Zero-Storage GPS';

  @override
  String get consentLocationBody => 'Sort nearby lawyers locally';

  @override
  String get consentEnter => 'I Understand & Enter';

  @override
  String get consentReadBoth =>
      'By entering you accept the full [privacy text] and the [terms of use].';

  @override
  String get consentReadPrivacy =>
      'By entering you accept the full [privacy text].';

  @override
  String get consentReadTerms => 'By entering you accept the [terms of use].';

  @override
  String get rightsHint => 'Type or speak, for example: arrest';

  @override
  String get rightsSpeak => 'Speak';

  @override
  String get rightsFind => 'Find my rights';

  @override
  String get rightsEmergency => 'Police stopped or arrested someone?';

  @override
  String get rightsEmergencyOpens =>
      'Opens your rights, the family alert and the helplines';

  @override
  String get rightsConstitution => 'Constitution of Pakistan';

  @override
  String get rightsReviewed => 'Reviewed summary';

  @override
  String get rightsNotReviewed => 'Not reviewed yet';

  @override
  String get rightsReadMore => 'Read more';

  @override
  String get rightsBrowse => 'Browse by article';

  @override
  String get rightsAskFirst => 'Write or say what happened first.';

  @override
  String get rightsNoSpeech =>
      'This phone cannot turn speech into text. Write what happened, or use the microphone on your keyboard.';

  @override
  String get rightsNoMatch => 'No article matches';

  @override
  String get rightsNoMatchHelp =>
      'Try a shorter word, such as \"arrest\" or \"police\", or take a book from the shelf.';

  @override
  String rightsArticleTitle(String number, String title) {
    return 'Article $number · $title';
  }

  @override
  String get offlineBanner =>
      'Rights and the Emergency guide still work. Lawyer search needs internet.';

  @override
  String get offlineChip => 'Offline';

  @override
  String get offlineStored => 'Stored';

  @override
  String get offlineReviewed => 'Works offline · reviewed summary';

  @override
  String get offlineNotReviewed => 'Works offline · not reviewed yet';

  @override
  String get offlineFindLawyer => 'Find a lawyer (needs internet)';

  @override
  String get offlineSync =>
      'Your history and requests sync when you are back online.';

  @override
  String get offlineWorks => 'Works offline';

  @override
  String get offlineWorksArticles => 'Articles 8 to 28 with simple summaries';

  @override
  String get offlineWorksGuide => 'Emergency guide and family alert';

  @override
  String get offlineWorksHistory => 'Your saved history';

  @override
  String get offlineNeeds => 'Needs internet';

  @override
  String get offlineNeedsLawyers => 'Lawyer search and requests';

  @override
  String get offlineNeedsUpdates => 'Updates on your case';

  @override
  String get guideSmsTitle => 'Family Location SMS Alert';

  @override
  String get guideContact => 'Emergency Contact';

  @override
  String get guideSendWithPlace => 'Open Pre-Filled SMS + GPS Pin';

  @override
  String get guideSend => 'Open Pre-Filled SMS';

  @override
  String get guideLocating => 'Finding your location…';

  @override
  String get guideNoPlaceOff =>
      'The SMS has no location, because location is off on this phone.';

  @override
  String get guideNoPlaceDenied =>
      'The SMS has no location, because the app may not use it.';

  @override
  String get guideNoPlaceFound =>
      'The SMS has no location, because the phone did not find it in time.';

  @override
  String get guideFamilyNumber => 'A family member\'s number';

  @override
  String get guideSaveContact =>
      'No emergency contact is saved. [Save one in My Profile]';

  @override
  String get guideHelplines => 'Verified Legal Aid Helplines';

  @override
  String guideCall(String number) {
    return 'Call $number';
  }

  @override
  String get guideDraft => 'These steps are a draft, not yet legally reviewed.';

  @override
  String get guideRights => 'Your rights';

  @override
  String get guideAvoid => 'What to avoid';

  @override
  String emergencyFamilyPlace(String link) {
    return 'I am here: $link';
  }

  @override
  String get directoryLoadingNote =>
      'This usually takes a few seconds. You can still read your rights while you wait.';

  @override
  String get directoryNobody => 'No lawyers have joined yet.';

  @override
  String get discoverCategories => 'Top categories';

  @override
  String get discoverNearby => 'Nearby lawyers';

  @override
  String get discoverTop => 'Top lawyers';

  @override
  String get discoverRights => 'Rights';

  @override
  String get nearbyTitle => 'Nearby Lawyers';

  @override
  String get nearbyMe => 'Near Me (GPS)';

  @override
  String get nearbyLocating => 'Finding you…';

  @override
  String nearbyCity(String city) {
    return 'City: $city';
  }

  @override
  String get nearbyAllCities => 'All cities';

  @override
  String get nearbyChooseCity => 'Choose a city';

  @override
  String get nearbyOtherCities => 'Lawyers in other cities';

  @override
  String get nearbyNote =>
      'Not sure which lawyer you need? Browse by category or [filter by fee, language and distance].';

  @override
  String get nearbyBrowse => 'Browse categories';

  @override
  String get nearbyPopular => 'Popular categories';

  @override
  String get nearbyMore => 'Show more';

  @override
  String get nearbyNoPlace =>
      'The phone did not find its location. Try again, or choose a city.';

  @override
  String distanceKm(String km) {
    return '$km km';
  }

  @override
  String distanceAbout(String km) {
    return 'about $km km';
  }

  @override
  String distanceAway(String distance) {
    return '$distance away';
  }

  @override
  String yearsExperience(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years yrs exp',
      one: '1 yr exp',
    );
    return '$_temp0';
  }

  @override
  String yearsShort(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years yrs',
      one: '1 yr',
    );
    return '$_temp0';
  }

  @override
  String get freeCases => 'Free cases';

  @override
  String get ratingNone => 'No ratings yet';

  @override
  String ratingSpoken(String average, int count) {
    return '$average of 5 stars, $count ratings';
  }

  @override
  String get lawyerSendRequest => 'Send Request';

  @override
  String get lawyerReport => 'Report';

  @override
  String get filterDistance => 'Distance';

  @override
  String get filterAny => 'Any';

  @override
  String get filterFee => 'Consultation fee';

  @override
  String filterFeeUpTo(String amount) {
    return 'Up to Rs. $amount';
  }

  @override
  String get filterFeeAny => 'Any fee';

  @override
  String get filterRating => 'Minimum rating';

  @override
  String filterRatingFrom(String rating) {
    return '$rating+ stars';
  }

  @override
  String get filterCategory => 'Category';

  @override
  String get filterLanguage => 'Language';

  @override
  String get filterAvailable => 'Available now';

  @override
  String filterMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lawyers match',
      one: '1 lawyer matches',
      zero: 'No lawyer matches',
    );
    return '$_temp0';
  }

  @override
  String get filterSaved => 'Saved filters';

  @override
  String get filterSavedNone =>
      'The last filters you apply are kept here, on this phone.';

  @override
  String get placeOffChip => 'No GPS';

  @override
  String get placeOffTitle => 'Location\nis off';

  @override
  String get placeOffText =>
      'Choose a city to see lawyers, or turn on location to sort by distance. Your location is never saved.';

  @override
  String get placeOffTurnOn => 'Turn on location';

  @override
  String get placeOffContinue => 'Continue with city';

  @override
  String get placeOffNote =>
      'Your exact location is used only to sort lawyers by distance. It is never saved.';

  @override
  String get placeOffHow => 'How distance sorting works';

  @override
  String get placeOffNearest => 'Nearest lawyers appear first';

  @override
  String get placeOffChange => 'You can change the city any time';

  @override
  String get placeOffRights =>
      'Turning location off never blocks you from reading your rights';

  @override
  String get filterAlsoBusy => 'Also unavailable';

  @override
  String get discoverNoName => 'No lawyer has this name.';

  @override
  String get portfolioAreas => 'Practice areas';

  @override
  String get portfolioCases => 'Cases handled';

  @override
  String get feeFree => 'Free';

  @override
  String get requestStep => 'Step 1 of 1';

  @override
  String get requestPurpose => 'Purpose';

  @override
  String get requestConsultation => 'Just a consultation';

  @override
  String get requestDescribe => 'Describe your question';

  @override
  String get requestRights => 'Matched rights (optional)';

  @override
  String get requestSharePhone => 'Share my phone number if the lawyer accepts';

  @override
  String get requestPhone => 'Your phone number';

  @override
  String get requestPhoneSaved => 'It is saved in My Profile.';

  @override
  String get requestPhoneWrong => 'Enter a phone number with digits only.';

  @override
  String get requestSeesShared =>
      'The lawyer sees your name, city, description and the matched articles. Your number stays hidden until they accept.';

  @override
  String get requestSeesHidden =>
      'The lawyer sees your name, city, description and the matched articles. Your number stays hidden unless you share it later.';

  @override
  String get requestNotAdvice => 'Information, not legal advice.';

  @override
  String get nextSteps => 'What happens next';

  @override
  String get stepReceives => 'The lawyer receives your request.';

  @override
  String get stepAccepts =>
      'If they accept and share their number, you can call them and share documents.';

  @override
  String get stepDetails => 'Then you can send more details any time.';

  @override
  String get stepReviews => 'The lawyer reviews your request.';

  @override
  String get stepCalls =>
      'If they accept and share their number, you can call them.';

  @override
  String get stepDocuments =>
      'You can share documents through WhatsApp or email.';

  @override
  String get sentTitle => 'Request Sent';

  @override
  String get sentHeading => 'Request sent';

  @override
  String get sentChip => 'Sent';

  @override
  String sentText(String name) {
    return '$name will review it. You will see the status in History.';
  }

  @override
  String get sentSomebody => 'The lawyer';

  @override
  String get sentStatus => 'Status';

  @override
  String get sentPhoneAccepted => 'Hidden until accepted';

  @override
  String get sentPhoneLater => 'Hidden until you share it';

  @override
  String get sentHistory => 'View in History';

  @override
  String get sentBack => 'Back to lawyers';

  @override
  String get reportTitle => 'Report Lawyer';

  @override
  String get reportToAdmin => 'To Admin';

  @override
  String get reportWhat => 'What happened?';

  @override
  String get reportNote =>
      'Your report goes to the admin for review. Reports are handled in the Reports tab of the admin console.';

  @override
  String get reportSend => 'Send to Admin';

  @override
  String get reportStepReviews => 'The admin reviews your report.';

  @override
  String get reportStepDecides =>
      'The admin can dismiss it or suspend the lawyer.';

  @override
  String get reportStepFlags => 'Repeated reports about a lawyer are flagged.';

  @override
  String get requestView => 'View your request';

  @override
  String get requestOpen => 'You already have an open request to this lawyer.';

  @override
  String get requestPhoneNotSaved =>
      'Your phone number could not be saved, so nothing was sent. Please try again.';

  @override
  String get historyTitle => 'My Cases & History';

  @override
  String get historyNothing =>
      'Nothing here yet. Your requests, cases and saved questions will appear here.';

  @override
  String get historyFailed => 'Your requests and cases could not be loaded.';

  @override
  String get historyLatest => 'Latest update:';

  @override
  String get historyUpdates => 'All updates';

  @override
  String get historyProgress => 'Case progress';

  @override
  String get historyNotShared =>
      'The lawyer stopped sharing this case. You see what was shared before.';

  @override
  String get historyNotListed => 'Lawyer not listed now';

  @override
  String get historyDates => 'Upcoming dates';

  @override
  String historyHearing(String title) {
    return 'Hearing · $title';
  }

  @override
  String get historyDocuments =>
      'Send documents to your lawyer through WhatsApp or email. HaqSathi does not store them.';

  @override
  String get historyHelp => 'Need more help?';

  @override
  String get historyHelpAsk => 'Ask a new question in Ask Rights';

  @override
  String get historyHelpLawyer => 'Find another lawyer in the Lawyers tab';

  @override
  String get statusAccepted => 'Accepted';

  @override
  String get statusDeclined => 'Declined';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get purposeEmergency => 'Emergency';

  @override
  String get purposeLegalIssue => 'Legal issue';

  @override
  String get purposeConsultation => 'Consultation';

  @override
  String get requestMine => 'My request';

  @override
  String get requestWaiting =>
      'No answer after 3 days: you can ask another lawyer.';

  @override
  String get requestFindOther => 'Find another lawyer';

  @override
  String get requestCancel => 'Cancel request';

  @override
  String get requestCancelTitle => 'Cancel this request?';

  @override
  String get requestCancelWhat =>
      'The lawyer will be told. This cannot be undone.';

  @override
  String get requestCancelKeep => 'Keep it';

  @override
  String get requestCancelFailed =>
      'Could not confirm that the request was cancelled. Pull down to check.';

  @override
  String get callLawyer => 'Call Lawyer';

  @override
  String get callCitizen => 'Call';

  @override
  String callFailed(String number) {
    return 'The phone app could not be opened. Dial $number yourself.';
  }

  @override
  String get whatsApp => 'WhatsApp';

  @override
  String get whatsAppFailed => 'WhatsApp could not be opened.';

  @override
  String get phoneLawyerHidden =>
      'The lawyer has not shared a phone number yet.';

  @override
  String get phoneCitizenHidden =>
      'The citizen has not shared a phone number yet.';

  @override
  String get phoneCannot =>
      'Phone numbers cannot be shared on this request now.';

  @override
  String get phoneFailed => 'Phone sharing could not be loaded.';

  @override
  String get phoneUnconfirmed =>
      'Could not confirm whether your number is shared.';

  @override
  String get phoneNotChanged => 'Not changed. Please try again.';

  @override
  String get phoneShare => 'Share my phone number';

  @override
  String get phoneShareCitizen => 'Share my phone number with this citizen';

  @override
  String get phoneStop => 'Stop sharing my phone number';

  @override
  String get phoneAdd => 'Add my phone number';

  @override
  String get phoneAddFirst => '[Save your phone number] in your profile first.';

  @override
  String get phoneShareTitle => 'Share your phone number?';

  @override
  String get phoneShareLawyerSees =>
      'Only this lawyer can see it, for this request only. You can stop at any time, and it stops when the request ends. The lawyer may have saved it by then.';

  @override
  String get phoneShareCitizenSees =>
      'Only this citizen can see it, for this request only. You can stop at any time, and it stops when the request ends. The citizen may have saved it by then.';

  @override
  String get phoneShareYes => 'Share';

  @override
  String get endUnconfirmed =>
      'Could not confirm whether the request has ended.';

  @override
  String get endNotDone => 'Not ended. Please try again.';

  @override
  String get shareFile => 'Share PDF / FIR via Phone Share Sheet';

  @override
  String get shareFileFailed => 'The file could not be shared.';

  @override
  String get rateLawyer => 'Rate this lawyer';

  @override
  String get rateNote =>
      'You can rate each lawyer once. Everyone sees the average, never your name.';

  @override
  String rateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get rateSend => 'Send rating';

  @override
  String rateDone(int stars) {
    return 'Thank you. You gave $stars of 5 stars.';
  }

  @override
  String get rateAlready => 'You have rated this lawyer already.';

  @override
  String get rateRefused =>
      'This lawyer cannot be rated now. Nothing was saved.';

  @override
  String get rateFailed =>
      'Could not confirm your rating. Check your internet and try again.';

  @override
  String get questionSaved => 'Saved question';

  @override
  String get questionWaits => 'Only on this phone, until there is internet.';

  @override
  String questionsAll(int count) {
    return 'Show all $count questions';
  }

  @override
  String get questionsFailed => 'Your saved questions could not be loaded.';

  @override
  String get profileChangeName => 'Change my name';

  @override
  String get profileStored =>
      'Stored: your questions and lawyer requests. Not stored: your location.';

  @override
  String get historyDelete => 'Delete my history';

  @override
  String get historyDeleteTitle => 'Delete your history?';

  @override
  String get historyDeleteWhat =>
      'This deletes every question you asked, from your account and from this phone. Your requests and cases stay. It cannot be undone.';

  @override
  String get historyDeleteYes => 'Delete';

  @override
  String get historyDeleted => 'Your questions were deleted.';

  @override
  String get historyNotDeleted =>
      'Your questions could not be deleted. Check your internet and try again.';

  @override
  String get settingsMore => 'More settings';

  @override
  String get noticesTitle => 'Notices';

  @override
  String noticesNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new',
      zero: 'Nothing new',
    );
    return '$_temp0';
  }

  @override
  String get activityTitle => 'Your activity';

  @override
  String activityCounts(int requests, int cases) {
    return 'Requests: $requests · Shared cases: $cases';
  }

  @override
  String get applicationNone => 'Not applied yet';

  @override
  String get applicationPending => 'Pending review';

  @override
  String get applicationRejected => 'Rejected';

  @override
  String get loading => 'Loading…';

  @override
  String get notLoaded => 'Could not load';

  @override
  String get voiceNoteForClient => 'Voice note for the client';

  @override
  String get voiceNoteFromLawyer => 'Voice note from your lawyer';

  @override
  String get voiceNoteAdd =>
      'Record a voice note for the client, up to 1 minute';

  @override
  String get voiceNoteRecord => 'Start recording';

  @override
  String get voiceNoteRecording => 'Recording';

  @override
  String get voiceNoteStop => 'Stop recording';

  @override
  String get voiceNotePlay => 'Play';

  @override
  String get voiceNoteStopPlaying => 'Stop';

  @override
  String get voiceNoteRemove => 'Remove';

  @override
  String get voiceNoteShared => 'Shared';

  @override
  String get voiceNoteShare => 'Share with the client';

  @override
  String get voiceNoteMenuAdd => 'Add a voice note';

  @override
  String get voiceNoteMenuRemove => 'Remove the voice note';

  @override
  String get voiceNoteRemoveTitle => 'Remove the voice note?';

  @override
  String get voiceNoteRemoveWhat => 'The client can no longer play it.';

  @override
  String get voiceNoteDenied =>
      'HaqSathi may not use the microphone. Allow it in the phone\'s settings to record.';

  @override
  String get voiceNoteNoRecording =>
      'The phone could not record. Please try again.';

  @override
  String get voiceNoteNoSound =>
      'The voice note could not be played. Check your connection and try again.';

  @override
  String get voiceNoteNotDone =>
      'Not done. Check your connection and try again.';

  @override
  String get voiceNoteNotSaved =>
      'The case is saved, but the voice note is not. Add it from the menu of the case.';

  @override
  String get dayToday => 'Today';

  @override
  String get dayTomorrow => 'Tomorrow';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String get verifiedAdvocate => 'Verified Advocate';

  @override
  String requestsNewCount(int count) {
    return '$count New';
  }

  @override
  String requestsFilterNew(int count) {
    return 'New ($count)';
  }

  @override
  String requestsFilterAccepted(int count) {
    return 'Accepted ($count)';
  }

  @override
  String requestsFilterDeclined(int count) {
    return 'Declined ($count)';
  }

  @override
  String get requestsNew => 'New';

  @override
  String get requestsAccepted => 'Accepted';

  @override
  String get requestsDeclined => 'Declined';

  @override
  String get requestsGetMore => 'Get more requests';

  @override
  String get requestsOpenNote =>
      'Open a request to see the situation and the articles the citizen matched.';

  @override
  String get requestCitizen => 'Citizen';

  @override
  String get casesTitle => 'My Cases';

  @override
  String get casesNew => 'New Case';

  @override
  String get casesNote =>
      'Updates marked Visible to client are shared with the client you notified.';

  @override
  String caseClient(String name) {
    return 'Client: $name';
  }

  @override
  String get caseClose => 'Close case';

  @override
  String caseMoveTo(String stage) {
    return 'Move to $stage';
  }

  @override
  String get caseUpdateTitle => 'Quick Case Update';

  @override
  String get caseUpdateHint => 'Adjourned to 12 Dec · Bring FIR copy';

  @override
  String get caseUpdateFor => 'Case';

  @override
  String get caseUpdateNotify => 'Notify client automatically';

  @override
  String get caseReminderOn => 'Remind me 1 day before';

  @override
  String get caseReminderOff => 'Remove the reminder';

  @override
  String get requestOpenIt => 'Open the request';

  @override
  String get caseTitle => 'Case title';

  @override
  String get caseClientName => 'Client name';

  @override
  String get caseCourt => 'Court / place';

  @override
  String get caseType => 'Case type';

  @override
  String get caseDate => 'Date';

  @override
  String get caseTime => 'Time';

  @override
  String get caseDateChoose => 'Choose a date';

  @override
  String get caseTimeChoose => 'Choose a time';

  @override
  String get caseRemind => 'Remind me';

  @override
  String get caseRemindNone => 'None';

  @override
  String get caseRemindDay => '1 day before';

  @override
  String get caseFee => 'Fee (Rs.)';

  @override
  String get casePayment => 'Payment';

  @override
  String get casePrivateNotes => 'Private notes (only you can see)';

  @override
  String get caseNotify => 'Notify client';

  @override
  String get caseNotifyNobody => 'Nobody';

  @override
  String caseNotifyPerson(String name) {
    return '$name (accepted request)';
  }

  @override
  String get caseNotifyClient => 'The client of this request';

  @override
  String get caseNotifyNoRequest =>
      'Only a case made from an accepted request can be shared.';

  @override
  String get caseNotifyVoice =>
      'Choose who hears the voice note, or remove it.';

  @override
  String get caseOnlyYou =>
      'Only you will see this case. A client can only be chosen now, not later.';

  @override
  String caseClientSees(String name) {
    return 'Only $name will see the title, date, court, stage, shared updates and voice note. Private notes and fees stay with you.';
  }

  @override
  String get caseSave => 'Save Case';

  @override
  String get casePaidNotSaved =>
      'The case is saved, but not that the fee is paid. Use Mark Paid on the case.';

  @override
  String get earningsMonth => 'Month';

  @override
  String get earningsByArea => 'Cases by practice area';

  @override
  String get earningsDonePending => 'Done and pending';

  @override
  String get earningsCompleted => 'Completed';

  @override
  String get earningsPending => 'Pending';

  @override
  String get earningsTaken => 'Free cases taken so far';

  @override
  String casesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cases',
      one: '1 case',
    );
    return '$_temp0';
  }

  @override
  String get earningsPayments => 'Payments';

  @override
  String get earningsMore => 'Average fee and courts';

  @override
  String get earningsNote =>
      'HaqSathi does not process payments. It shows only the fees you enter.';

  @override
  String get profileEdit => 'Edit Profile';

  @override
  String get profileStopEditing => 'Stop editing';

  @override
  String get profileSaveChanges => 'Save Profile Changes';

  @override
  String get profileCourtsAreas => 'Courts & Practice Areas';

  @override
  String get profileChamber => 'Chamber & Office Hours';

  @override
  String get profileOfficeHours => 'Office hours';

  @override
  String get profileHoursHelp =>
      'One line for each day, for example: Mon to Sat: 10 am to 5 pm';

  @override
  String get profileHighlightsHelp => 'One line for each. Do not name clients.';

  @override
  String get profileCases => 'Cases';

  @override
  String get profileFee => 'Fee';

  @override
  String get adminConsole => 'Admin Console';

  @override
  String get adminSuper => 'Super Admin';

  @override
  String get adminTabOverview => 'Overview';

  @override
  String get adminTabLawyers => 'Lawyers';

  @override
  String get adminTabReports => 'Reports';

  @override
  String get adminTabContent => 'Content';

  @override
  String get adminFooter => 'Verification & Governance';

  @override
  String get adminQuestions => 'Questions asked';

  @override
  String get adminQuestionsTotal => 'Total';

  @override
  String get adminQuestionsWeek => 'This week';

  @override
  String get adminSearched => 'Most searched articles (counts only)';

  @override
  String get adminSearchedNone =>
      'No article was found five times in the last 30 days.';

  @override
  String adminArticle(String number, String title) {
    return 'Article $number ($title)';
  }

  @override
  String get adminQueue => 'Queue';

  @override
  String get adminVerifyTitle => 'Verify Advocate';

  @override
  String get adminPending => 'Pending';

  @override
  String get adminLicenseNo => 'Bar License No.';

  @override
  String get adminCitySpecialty => 'City & Specialty';

  @override
  String get adminEducation => 'Education & Enrolment';

  @override
  String get adminNotGiven => 'Not given';

  @override
  String get adminBarCard => 'Photo of the bar card';

  @override
  String get adminBarCardNone => 'No photo of the bar card';

  @override
  String get adminView => 'View';

  @override
  String get adminBarCardFailed => 'The photo could not be loaded. Try again.';

  @override
  String get adminDecision => 'Verification Decision';

  @override
  String get adminApprove => 'Approve & Publish Profile';

  @override
  String get adminRejectHint => 'If rejecting, enter reason for advocate...';

  @override
  String get adminReject => 'Reject with Reason';

  @override
  String get adminRejectMissing =>
      'Write the reason first. The advocate reads it.';

  @override
  String get adminChecklist => 'Review checklist';

  @override
  String get adminCheckLicense => 'License number provided';

  @override
  String get adminCheckCouncil => 'Bar council listing found';

  @override
  String get adminCheckCity => 'Courts and city match the profile';

  @override
  String get adminCheckEducation => 'Education details complete';

  @override
  String get adminCheckFirst =>
      'Check the bar council\'s list and the city first, then tick both.';

  @override
  String get adminDecisions => 'Recent decisions';

  @override
  String get adminDecisionsNone => 'No decisions yet.';

  @override
  String get adminApproved => 'Approved';

  @override
  String adminRejectedBecause(String reason) {
    return 'Rejected: $reason';
  }

  @override
  String adminOpenCount(int count) {
    return '$count Open';
  }

  @override
  String get adminReportedByCitizen => 'Reported by a citizen';

  @override
  String adminFlagged(int count) {
    return 'Reported by $count people';
  }

  @override
  String get adminSummaryAudit => 'Article Summary Audit';

  @override
  String adminSummaryCount(int done, int all) {
    return '$done of $all reviewed';
  }

  @override
  String get adminSummaryNone => 'No reviewer is recorded yet.';

  @override
  String adminSummaryBy(String number, String name, String date) {
    return 'Article $number: reviewed by $name, $date';
  }

  @override
  String get adminSummaryOpen => 'Record a review';

  @override
  String get adminActivityLog => 'Recent Admin Activity Log';

  @override
  String get adminRules => 'Report rules';

  @override
  String get adminRuleFlag => 'Three or more reports flag a lawyer in red';

  @override
  String get adminRuleLog => 'Every action is added to the audit log';

  @override
  String get adminClosed => 'Closed reports';

  @override
  String get adminLogSummary => 'Audit log summary';

  @override
  String get adminApprovalsToday => 'Approvals today';

  @override
  String get adminRejectionsToday => 'Rejections today';

  @override
  String get adminSuspensionsWeek => 'Suspensions this week';

  @override
  String get adminHelplines => 'Helplines';

  @override
  String get adminHelplineAdd => 'Add a helpline';

  @override
  String get adminHelplineEdit => 'Change the helpline';

  @override
  String get adminHelplineRemove => 'Remove';

  @override
  String adminHelplineRemoveAsk(String name) {
    return 'Remove $name? The app no longer shows it on the Emergency Guide.';
  }

  @override
  String get adminHelplineNameEn => 'Name in English';

  @override
  String get adminHelplineNameUr => 'Name in Urdu';

  @override
  String get adminHelplinePhone => 'Number';

  @override
  String get adminHelplineArea => 'Where it answers';

  @override
  String get adminHelplineSource => 'Official page (https://…)';

  @override
  String get adminHelplineNoteEn => 'Note in English (optional)';

  @override
  String get adminHelplineNoteUr => 'Note in Urdu (optional)';

  @override
  String get adminHelplineNotes =>
      'Write the note in both languages or in none.';

  @override
  String get adminFieldNeeded => 'Fill in this field.';

  @override
  String get adminPhoneWrong =>
      'Only digits, spaces and hyphens, for example 1099.';

  @override
  String get adminSourceWrong =>
      'Give the address of the official page. It starts with https://';

  @override
  String get adminContentSave => 'Save';

  @override
  String get adminContentSaved =>
      'Saved. Everybody sees it the next time they are online.';

  @override
  String get adminContentInvalid =>
      'The server did not accept this. Check the fields.';

  @override
  String get adminContentNotDone =>
      'Not confirmed. Check your connection and look at the list before you try again.';

  @override
  String get adminContentFailed => 'The content could not be loaded.';

  @override
  String get adminArticles => 'Article summaries';

  @override
  String get adminArticlesNote =>
      'Record a review only after a lawyer has read both summaries of that article. The app then shows the name and the date. When a summary changes, the review no longer counts.';

  @override
  String get adminNotReviewed => 'Not reviewed';

  @override
  String get adminReviewed => 'Reviewed';

  @override
  String get adminReviewOld => 'The text changed after this review.';

  @override
  String get adminReviewerName => 'Name of the reviewer';

  @override
  String get adminReviewedOn => 'Reviewed on';

  @override
  String get adminReviewConfirmNeeded => 'Confirm this first.';

  @override
  String get adminReviewRemove => 'Remove the review';

  @override
  String get adminReviewSure =>
      'This person is a lawyer and has read both summaries.';

  @override
  String get adminApplicationGone =>
      'This application is no longer waiting for a decision.';

  @override
  String get adminWaiting => 'Waiting for a decision';

  @override
  String get adminNowApproved => 'Approved. The profile is published.';

  @override
  String get adminNowRejected => 'Rejected. The advocate reads your reason.';

  @override
  String get applicationArea => 'Main practice area';

  @override
  String get applicationChoose => 'Choose one.';

  @override
  String get applicationEducation => 'Education';

  @override
  String get applicationEducationNote =>
      'For example: LLB (Hons), University of Peshawar, 2014';

  @override
  String get applicationPhoto => 'Photo of your bar card (optional)';

  @override
  String get applicationPhotoNote =>
      'Only you and the administrators of HaqSathi can see it. It is deleted with your account.';

  @override
  String get applicationPhotoAdd => 'Add a photo';

  @override
  String get applicationPhotoChange => 'Choose another photo';

  @override
  String get applicationPhotoAdded => 'Your bar card is added';

  @override
  String get applicationPhotoBefore =>
      'The photo from your last application stays';

  @override
  String get applicationPhotoRemove => 'Remove the photo';

  @override
  String get applicationPhotoUnreadable =>
      'This photo cannot be opened. Choose another one.';

  @override
  String get applicationPhotoFailed =>
      'The photo could not be sent, so nothing was sent. Try again, or remove the photo.';

  @override
  String get applicationCity => 'City';

  @override
  String get deleteAccountFiles =>
      'A voice note or the photo of your bar card could not be deleted, so your account was not deleted. Check your connection and try again.';

  @override
  String get proBono => 'Pro Bono';

  @override
  String get consentBefore => 'Before\nyou enter';

  @override
  String adminToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lawyers to review',
      one: '1 lawyer to review',
      zero: 'No lawyer is waiting',
    );
    return '$_temp0';
  }

  @override
  String get adminOpenQueue => 'Open the queue';

  @override
  String get adminRejectLabel => 'If you reject, write the reason';

  @override
  String discoverCity(String city) {
    return 'City: $city. Change';
  }

  @override
  String requestTo(String name) {
    return 'To $name';
  }

  @override
  String get historyCases => 'Your cases';

  @override
  String get requestsYours => 'Your requests';

  @override
  String get casesNoHearing => 'No hearing planned';

  @override
  String get caseUpdateWrite => 'Write an update';

  @override
  String get rightsAsk => 'What happened?';

  @override
  String get rightsQuestion => 'Your question';

  @override
  String get rightsShelfEmpty =>
      'Type or speak what happened. The right book opens here.';

  @override
  String rightsBook(String number, String title) {
    return 'Article $number, $title';
  }

  @override
  String get rightsAlso => 'See also:';

  @override
  String get rightsFullArticle => 'Full article';

  @override
  String rightsPage(int page, int count) {
    return '$page of $count';
  }

  @override
  String get rightsNextPage => 'Next page';

  @override
  String get rightsPreviousPage => 'Previous page';

  @override
  String get offlineTitle => 'You are offline';

  @override
  String get authNotSetUp => 'Not set up yet. Use Google.';

  @override
  String get authSmsNotSent =>
      'The SMS could not be sent. Check the number, or use Google.';

  @override
  String get authWrongCode =>
      'This code is wrong or too old. Check it, or send a new one.';

  @override
  String get profileSignedInPhone => 'Signed in with your phone number';

  @override
  String get signUpTitle => 'Know your rights.\nReach a verified lawyer.';

  @override
  String get signUpOther => 'اپنے حقوق جانیں، تصدیق شدہ وکیل تک پہنچیں۔';

  @override
  String get signUpName => 'Full name';

  @override
  String get signUpNameHint => 'Your name';

  @override
  String get signUpPhone => 'Phone number';

  @override
  String get signUpSend => 'Send code';

  @override
  String get signUpSendAgain => 'Send again';

  @override
  String get signUpCode => 'Verification code (OTP)';

  @override
  String get signUpVerified => 'Verified ✓';

  @override
  String get signUpContinue => 'Continue';

  @override
  String get signUpOr => 'or';

  @override
  String get signUpGoogle => 'Google';

  @override
  String get signUpFacebook => 'Facebook';

  @override
  String get signUpNameFirst => 'Enter your name first.';

  @override
  String get signUpPhoneFirst => 'Enter your phone number first.';

  @override
  String get signUpPhoneWrong =>
      'Enter a mobile number, for example 300 1234567.';

  @override
  String get signUpSendFirst => 'Press “Send code” first.';

  @override
  String get signUpCodeMissing => 'Enter the 6 digits of the code.';

  @override
  String get signUpSent => 'The code is on its way by SMS.';

  @override
  String get signUpChecking => 'Checking the code…';

  @override
  String get signUpNew => 'New here? [Sign up]';

  @override
  String get bellAdmin => 'Waiting applications and reports';

  @override
  String discoverAdvocate(String area) {
    return 'Advocate, $area';
  }

  @override
  String get profileSignedInEmail => 'Signed in with your email';

  @override
  String get signUpEmail => 'Email';

  @override
  String get signUpPassword => 'Password';

  @override
  String get signUpPasswordHint => 'At least 8 characters';

  @override
  String get signUpShowPassword => 'Show password';

  @override
  String get signUpHidePassword => 'Hide password';

  @override
  String get signUpEmailWrong =>
      'Enter your email address, for example name@example.com.';

  @override
  String get signUpPasswordFirst => 'Enter your password.';

  @override
  String get signUpPasswordShort =>
      'Use at least 8 characters for the password.';

  @override
  String get signUpEntering => 'Signing in…';

  @override
  String get authEmailTaken =>
      'This email already has an account. Sign in instead.';

  @override
  String get authWeakPassword => 'Choose a stronger password.';

  @override
  String get authEmailNotConfirmed =>
      'This account is not active yet. Please try again later.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotTitle => 'New password';

  @override
  String get forgotWhat =>
      'We send a code to your email. With it you choose a new password.';

  @override
  String get forgotSent =>
      'If this email has an account, a code is on its way. Look in the spam folder too.';

  @override
  String get forgotCode => 'Code from the email';

  @override
  String get forgotCodeMissing =>
      'Enter all digits of the code from the email.';

  @override
  String get forgotCodeWrong =>
      'This code is wrong. Use the code from the newest email.';

  @override
  String get forgotCodeOld =>
      'This code is too old. Press “Send again” for a new one.';

  @override
  String get forgotNotSent =>
      'The email could not be sent. Please try again later.';

  @override
  String get forgotNew => 'New password';

  @override
  String get forgotSave => 'Save password';
}
