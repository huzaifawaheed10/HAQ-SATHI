import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
  ];

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get settingsTextSize;

  /// No description provided for @settingsTextNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get settingsTextNormal;

  /// No description provided for @settingsTextLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get settingsTextLarge;

  /// No description provided for @settingsDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get settingsDarkMode;

  /// No description provided for @directoryExperienceFilter.
  ///
  /// In en, this message translates to:
  /// **'Work experience'**
  String get directoryExperienceFilter;

  /// No description provided for @directoryExperienceUnderOne.
  ///
  /// In en, this message translates to:
  /// **'Under 1 year'**
  String get directoryExperienceUnderOne;

  /// No description provided for @directoryExperienceOneToFour.
  ///
  /// In en, this message translates to:
  /// **'1 to 5 years'**
  String get directoryExperienceOneToFour;

  /// No description provided for @directoryExperienceFiveToNine.
  ///
  /// In en, this message translates to:
  /// **'5 to 10 years'**
  String get directoryExperienceFiveToNine;

  /// No description provided for @directoryExperienceTenToFourteen.
  ///
  /// In en, this message translates to:
  /// **'10 to 15 years'**
  String get directoryExperienceTenToFourteen;

  /// No description provided for @directoryExperienceFifteenToNineteen.
  ///
  /// In en, this message translates to:
  /// **'15 to 20 years'**
  String get directoryExperienceFifteenToNineteen;

  /// No description provided for @directoryExperienceTwentyPlus.
  ///
  /// In en, this message translates to:
  /// **'20 years or more'**
  String get directoryExperienceTwentyPlus;

  /// No description provided for @directoryPashto.
  ///
  /// In en, this message translates to:
  /// **'Pashto'**
  String get directoryPashto;

  /// No description provided for @directoryFreeOnly.
  ///
  /// In en, this message translates to:
  /// **'Free cases only'**
  String get directoryFreeOnly;

  /// No description provided for @portfolioExperienceLabel.
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get portfolioExperienceLabel;

  /// No description provided for @portfolioConsultationLabel.
  ///
  /// In en, this message translates to:
  /// **'Consultation'**
  String get portfolioConsultationLabel;

  /// No description provided for @portfolioFeeValue.
  ///
  /// In en, this message translates to:
  /// **'Rs. {amount}'**
  String portfolioFeeValue(String amount);

  /// No description provided for @directoryFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter By'**
  String get directoryFilterTitle;

  /// No description provided for @directoryFilterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get directoryFilterApply;

  /// No description provided for @citizenNavRights.
  ///
  /// In en, this message translates to:
  /// **'Rights'**
  String get citizenNavRights;

  /// No description provided for @citizenNavEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get citizenNavEmergency;

  /// No description provided for @citizenNavLawyers.
  ///
  /// In en, this message translates to:
  /// **'Lawyers'**
  String get citizenNavLawyers;

  /// No description provided for @citizenNavHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get citizenNavHistory;

  /// No description provided for @portfolioOpen.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get portfolioOpen;

  /// No description provided for @portfolioTitle.
  ///
  /// In en, this message translates to:
  /// **'Advocate Profile'**
  String get portfolioTitle;

  /// No description provided for @portfolioVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get portfolioVerified;

  /// No description provided for @portfolioAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get portfolioAvailable;

  /// No description provided for @portfolioNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not accepting requests'**
  String get portfolioNotAvailable;

  /// No description provided for @portfolioLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading lawyer profile…'**
  String get portfolioLoading;

  /// No description provided for @portfolioError.
  ///
  /// In en, this message translates to:
  /// **'The lawyer profile could not be loaded. Try again.'**
  String get portfolioError;

  /// No description provided for @portfolioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This lawyer profile is no longer available.'**
  String get portfolioUnavailable;

  /// No description provided for @portfolioAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get portfolioAbout;

  /// No description provided for @portfolioCourtsLanguages.
  ///
  /// In en, this message translates to:
  /// **'Courts & languages'**
  String get portfolioCourtsLanguages;

  /// No description provided for @portfolioEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get portfolioEducation;

  /// No description provided for @portfolioHighlights.
  ///
  /// In en, this message translates to:
  /// **'Case highlights'**
  String get portfolioHighlights;

  /// No description provided for @portfolioOffice.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get portfolioOffice;

  /// No description provided for @portfolioDirections.
  ///
  /// In en, this message translates to:
  /// **'Get Directions'**
  String get portfolioDirections;

  /// No description provided for @portfolioDirectionsError.
  ///
  /// In en, this message translates to:
  /// **'No map app could open this office pin.'**
  String get portfolioDirectionsError;

  /// No description provided for @portfolioPhonePrivacy.
  ///
  /// In en, this message translates to:
  /// **'The phone number appears after the lawyer accepts your request and shares it.'**
  String get portfolioPhonePrivacy;

  /// No description provided for @directoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a Lawyer'**
  String get directoryTitle;

  /// No description provided for @directorySearch.
  ///
  /// In en, this message translates to:
  /// **'Search for a lawyer'**
  String get directorySearch;

  /// No description provided for @directoryReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get directoryReset;

  /// No description provided for @directoryIntro.
  ///
  /// In en, this message translates to:
  /// **'No emergency? You can still talk to a lawyer about any legal question, and ask before a problem grows.'**
  String get directoryIntro;

  /// No description provided for @directoryLoading.
  ///
  /// In en, this message translates to:
  /// **'Finding verified lawyers near you…'**
  String get directoryLoading;

  /// No description provided for @directoryError.
  ///
  /// In en, this message translates to:
  /// **'Lawyers could not be loaded. Check your connection and try again.'**
  String get directoryError;

  /// No description provided for @directoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No lawyers match. Change the filters or the city.'**
  String get directoryEmpty;

  /// No description provided for @directoryUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Name not provided'**
  String get directoryUnnamed;

  /// No description provided for @directoryProBono.
  ///
  /// In en, this message translates to:
  /// **'Takes free cases'**
  String get directoryProBono;

  /// No description provided for @directoryEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get directoryEnglish;

  /// No description provided for @directoryUrdu.
  ///
  /// In en, this message translates to:
  /// **'Urdu'**
  String get directoryUrdu;

  /// No description provided for @adminReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Lawyer verification'**
  String get adminReviewTitle;

  /// No description provided for @adminReviewLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading applications…'**
  String get adminReviewLoading;

  /// No description provided for @adminReviewError.
  ///
  /// In en, this message translates to:
  /// **'Applications could not be loaded. Check your access and try again.'**
  String get adminReviewError;

  /// No description provided for @adminReviewUncertain.
  ///
  /// In en, this message translates to:
  /// **'The decision could not be confirmed. Refresh the queue before trying again.'**
  String get adminReviewUncertain;

  /// No description provided for @adminReviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'No applications are waiting for review.'**
  String get adminReviewEmpty;

  /// No description provided for @adminReviewUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Name not provided'**
  String get adminReviewUnnamed;

  /// No description provided for @adminReviewNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Without a name this application cannot be approved. Reject it with a reason, so that the applicant can add the name.'**
  String get adminReviewNameMissing;

  /// No description provided for @adminReviewSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get adminReviewSubmitted;

  /// No description provided for @adminReviewConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm that you have independently verified the submitted license. Approval publishes the profile.'**
  String get adminReviewConfirm;

  /// No description provided for @lawyerApplicationTitle.
  ///
  /// In en, this message translates to:
  /// **'Lawyer application'**
  String get lawyerApplicationTitle;

  /// No description provided for @applicationIntro.
  ///
  /// In en, this message translates to:
  /// **'Give what the administrator needs to check your license. You remain a Citizen until approved.'**
  String get applicationIntro;

  /// No description provided for @applicationName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get applicationName;

  /// No description provided for @applicationNameNote.
  ///
  /// In en, this message translates to:
  /// **'You cannot change this name during review or after approval.'**
  String get applicationNameNote;

  /// No description provided for @applicationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name in letters, on one line and with at most 120 characters.'**
  String get applicationNameRequired;

  /// No description provided for @applicationLicense.
  ///
  /// In en, this message translates to:
  /// **'License number'**
  String get applicationLicense;

  /// No description provided for @applicationCouncil.
  ///
  /// In en, this message translates to:
  /// **'Bar council'**
  String get applicationCouncil;

  /// No description provided for @applicationRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a value on one line within the allowed length.'**
  String get applicationRequired;

  /// No description provided for @applicationSend.
  ///
  /// In en, this message translates to:
  /// **'Submit application'**
  String get applicationSend;

  /// No description provided for @applicationResubmit.
  ///
  /// In en, this message translates to:
  /// **'Resubmit application'**
  String get applicationResubmit;

  /// No description provided for @applicationLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your application…'**
  String get applicationLoading;

  /// No description provided for @applicationSaving.
  ///
  /// In en, this message translates to:
  /// **'Submitting your application…'**
  String get applicationSaving;

  /// No description provided for @applicationFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not load your application. Check your connection and try again.'**
  String get applicationFailed;

  /// No description provided for @applicationUncertain.
  ///
  /// In en, this message translates to:
  /// **'We could not confirm submission. Check your application status before trying again.'**
  String get applicationUncertain;

  /// No description provided for @applicationReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for rejection'**
  String get applicationReason;

  /// No description provided for @applicationStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Your application is pending administrator review.'**
  String get applicationStatusPending;

  /// No description provided for @applicationStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Your application was rejected. Correct your details before resubmitting.'**
  String get applicationStatusRejected;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get myProfile;

  /// No description provided for @profileSignedInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Signed in with Google'**
  String get profileSignedInGoogle;

  /// No description provided for @profileSignedInFacebook.
  ///
  /// In en, this message translates to:
  /// **'Signed in with Facebook'**
  String get profileSignedInFacebook;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profilePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone (shared with a lawyer only after they accept)'**
  String get profilePhone;

  /// No description provided for @profileCity.
  ///
  /// In en, this message translates to:
  /// **'My city'**
  String get profileCity;

  /// No description provided for @profileEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency contact (used by Family Alert)'**
  String get profileEmergency;

  /// No description provided for @profileTextError.
  ///
  /// In en, this message translates to:
  /// **'Use up to 120 characters on one line.'**
  String get profileTextError;

  /// No description provided for @profilePhoneError.
  ///
  /// In en, this message translates to:
  /// **'Use at least 3 digits and up to 32 characters. You can include a leading +, spaces, dashes and parentheses.'**
  String get profilePhoneError;

  /// No description provided for @profileLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your profile…'**
  String get profileLoading;

  /// No description provided for @profileLoadFailure.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load your profile. Please try again.'**
  String get profileLoadFailure;

  /// No description provided for @profileAccessFailure.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t confirm access to your profile. Check your account and consent before trying again.'**
  String get profileAccessFailure;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save Profile'**
  String get profileSave;

  /// No description provided for @profileSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving profile…'**
  String get profileSaving;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get profileSaved;

  /// No description provided for @profileDetailsFailure.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t confirm your profile changes. Check your connection and try again.'**
  String get profileDetailsFailure;

  /// No description provided for @profileContactsFailure.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t confirm your phone changes. Check your connection and try again.'**
  String get profileContactsFailure;

  /// No description provided for @profilePartial.
  ///
  /// In en, this message translates to:
  /// **'Name and city saved. We couldn’t confirm your phone changes.'**
  String get profilePartial;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi'**
  String get appTitle;

  /// No description provided for @bootstrapMissingConfig.
  ///
  /// In en, this message translates to:
  /// **'Development configuration is missing. Check the local configuration file and restart the app.'**
  String get bootstrapMissingConfig;

  /// No description provided for @bootstrapWrongProject.
  ///
  /// In en, this message translates to:
  /// **'The app is not configured for the approved development project. Check the local configuration and restart.'**
  String get bootstrapWrongProject;

  /// No description provided for @bootstrapWrongKey.
  ///
  /// In en, this message translates to:
  /// **'The development publishable key is invalid or is not the approved key. Check the local configuration and restart.'**
  String get bootstrapWrongKey;

  /// No description provided for @bootstrapInitFailed.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi could not start its development service. Check your connection and try restarting the app.'**
  String get bootstrapInitFailed;

  /// No description provided for @bootstrapUnsupportedBuild.
  ///
  /// In en, this message translates to:
  /// **'This build is not configured for release. Use the development build.'**
  String get bootstrapUnsupportedBuild;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Unable to sign in. Check your details and try again.'**
  String get authInvalidCredentials;

  /// No description provided for @authNetworkFailure.
  ///
  /// In en, this message translates to:
  /// **'Connection unavailable. Check your connection and try again.'**
  String get authNetworkFailure;

  /// No description provided for @authRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait and try again.'**
  String get authRateLimited;

  /// No description provided for @authSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get authSessionExpired;

  /// No description provided for @authProviderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The sign-in provider could not be opened. Please try again.'**
  String get authProviderUnavailable;

  /// No description provided for @authUnexpectedFailure.
  ///
  /// In en, this message translates to:
  /// **'Unable to continue. Please try again.'**
  String get authUnexpectedFailure;

  /// No description provided for @signInDescription.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google. A new account is a citizen account until a lawyer application is approved.'**
  String get signInDescription;

  /// No description provided for @citizenChoice.
  ///
  /// In en, this message translates to:
  /// **'Citizen'**
  String get citizenChoice;

  /// No description provided for @lawyerChoice.
  ///
  /// In en, this message translates to:
  /// **'Lawyer'**
  String get lawyerChoice;

  /// No description provided for @serverCitizen.
  ///
  /// In en, this message translates to:
  /// **'Current account: Citizen'**
  String get serverCitizen;

  /// No description provided for @openingProvider.
  ///
  /// In en, this message translates to:
  /// **'Opening sign-in…'**
  String get openingProvider;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @checkingAccount.
  ///
  /// In en, this message translates to:
  /// **'Checking your account…'**
  String get checkingAccount;

  /// No description provided for @accountError.
  ///
  /// In en, this message translates to:
  /// **'We could not check your account. Check your connection and try again.'**
  String get accountError;

  /// No description provided for @accountRestricted.
  ///
  /// In en, this message translates to:
  /// **'This account cannot be used for lawyer work right now. Sign out, or try again later.'**
  String get accountRestricted;

  /// No description provided for @accountInactive.
  ///
  /// In en, this message translates to:
  /// **'This account is inactive. Sign out or try again later.'**
  String get accountInactive;

  /// No description provided for @lawyerSuspended.
  ///
  /// In en, this message translates to:
  /// **'This lawyer account is suspended. Only an administrator can open it again.'**
  String get lawyerSuspended;

  /// No description provided for @accountReady.
  ///
  /// In en, this message translates to:
  /// **'You are signed in.'**
  String get accountReady;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Safety'**
  String get consentTitle;

  /// No description provided for @consentEnglishNotice.
  ///
  /// In en, this message translates to:
  /// **'The privacy text is in English only for now. An Urdu version is waiting for review.'**
  String get consentEnglishNotice;

  /// No description provided for @consentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This version of the app cannot show the current privacy text. Update the app, then try again.'**
  String get consentUnavailable;

  /// No description provided for @consentFailure.
  ///
  /// In en, this message translates to:
  /// **'We could not save your answer. Please try again.'**
  String get consentFailure;

  /// No description provided for @consentSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving your answer…'**
  String get consentSaving;

  /// No description provided for @askRights.
  ///
  /// In en, this message translates to:
  /// **'Ask Rights'**
  String get askRights;

  /// No description provided for @emergencyGuide.
  ///
  /// In en, this message translates to:
  /// **'Emergency Guide'**
  String get emergencyGuide;

  /// No description provided for @offlineNotice.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Ask Rights and the Emergency Guide work without internet.'**
  String get offlineNotice;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountCitizen.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account, your profile, your phone numbers, your requests and notices, your saved questions and ratings, an application as a lawyer with its photo, and your record of accepting the privacy text. A lawyer keeps their own record of a case, without a link to your account. Lawyers who accepted your requests are told that your account is not active. Reports you made stay for 2 years without your name. If your account is suspended or someone has blocked you, a mark made from your sign-in stays for 2 years, with the reason for the suspension. It is used only to recognise you if you sign up again.'**
  String get deleteAccountCitizen;

  /// No description provided for @deleteAccountLawyer.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account, your public profile with its ratings, your licence details, the photo of your bar card, your voice notes, and your private cases, notes and fees. Clients keep the updates you shared with them, but not the voice notes. People whose requests you accepted are told that you are not available. Reports and admin actions stay for 2 years without your name. If you are suspended, your licence number and the reason stay for 2 years too. If someone has blocked you, a mark made from your sign-in stays for 2 years. It is used only to recognise you if you sign up again.'**
  String get deleteAccountLawyer;

  /// No description provided for @deleteAccountAdmin.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account. The record of your admin actions stays for 2 years without your name.'**
  String get deleteAccountAdmin;

  /// No description provided for @deleteAccountContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get deleteAccountContinue;

  /// No description provided for @deleteAccountFinal.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get deleteAccountFinal;

  /// No description provided for @deleteAccountFinalYes.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get deleteAccountFinalYes;

  /// No description provided for @deleteAccountKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get deleteAccountKeep;

  /// No description provided for @deleteAccountDone.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted.'**
  String get deleteAccountDone;

  /// No description provided for @deleteAccountLastAdmin.
  ///
  /// In en, this message translates to:
  /// **'You are the only admin. Add another admin before you delete your account.'**
  String get deleteAccountLastAdmin;

  /// No description provided for @deleteAccountNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Deleting is not available yet. Your account was not deleted.'**
  String get deleteAccountNotAvailable;

  /// No description provided for @deleteAccountUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'We could not confirm that your account was deleted. Check your connection and try again.'**
  String get deleteAccountUnconfirmed;

  /// No description provided for @formerSuspension.
  ///
  /// In en, this message translates to:
  /// **'A deleted account with this licence number was suspended on {date} ({council}). Reason: {reason}'**
  String formerSuspension(String date, String council, String reason);

  /// No description provided for @formerSuspensionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Earlier suspensions could not be checked.'**
  String get formerSuspensionUnknown;

  /// No description provided for @notGovernment.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi is not a government app. It gives legal information, not legal advice.'**
  String get notGovernment;

  /// No description provided for @officialConstitution.
  ///
  /// In en, this message translates to:
  /// **'Official Constitution (PDF)'**
  String get officialConstitution;

  /// No description provided for @helplineSources.
  ///
  /// In en, this message translates to:
  /// **'Helpline sources'**
  String get helplineSources;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @emergencyFamilyMessage.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi alert: police have stopped or arrested me. Please check on me and help me reach a lawyer.'**
  String get emergencyFamilyMessage;

  /// No description provided for @termsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get termsTitle;

  /// No description provided for @termsDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft. Not yet reviewed by a lawyer.'**
  String get termsDraft;

  /// No description provided for @block.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get block;

  /// No description provided for @blockTitle.
  ///
  /// In en, this message translates to:
  /// **'Block this person?'**
  String get blockTitle;

  /// No description provided for @blockWhatItDoes.
  ///
  /// In en, this message translates to:
  /// **'Open requests and phone sharing with them end, and neither of you can send the other anything new. Updates already shared stay readable. They are not told. You can unblock in Settings.'**
  String get blockWhatItDoes;

  /// No description provided for @blockConfirm.
  ///
  /// In en, this message translates to:
  /// **'Block this person'**
  String get blockConfirm;

  /// No description provided for @blockDone.
  ///
  /// In en, this message translates to:
  /// **'Blocked. You can unblock in Settings.'**
  String get blockDone;

  /// No description provided for @blockFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm that they are blocked. Check Blocked people in Settings and try again.'**
  String get blockFailed;

  /// No description provided for @blockedPeople.
  ///
  /// In en, this message translates to:
  /// **'Blocked people'**
  String get blockedPeople;

  /// No description provided for @blockedNobody.
  ///
  /// In en, this message translates to:
  /// **'You have not blocked anyone.'**
  String get blockedNobody;

  /// No description provided for @blockedNoName.
  ///
  /// In en, this message translates to:
  /// **'A person without a name'**
  String get blockedNoName;

  /// No description provided for @blockedPeopleError.
  ///
  /// In en, this message translates to:
  /// **'The list could not be loaded. Try again.'**
  String get blockedPeopleError;

  /// No description provided for @unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get unblock;

  /// No description provided for @unblockFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm that they are unblocked. Check the list and try again.'**
  String get unblockFailed;

  /// No description provided for @reportPerson.
  ///
  /// In en, this message translates to:
  /// **'Report this person'**
  String get reportPerson;

  /// No description provided for @reportPersonWho.
  ///
  /// In en, this message translates to:
  /// **'An administrator reads the report. The other person does not see it.'**
  String get reportPersonWho;

  /// No description provided for @reportPersonReason.
  ///
  /// In en, this message translates to:
  /// **'What is wrong?'**
  String get reportPersonReason;

  /// No description provided for @reportPersonDetails.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get reportPersonDetails;

  /// No description provided for @reportPersonNeedsReason.
  ///
  /// In en, this message translates to:
  /// **'Say what is wrong.'**
  String get reportPersonNeedsReason;

  /// No description provided for @reportPersonSend.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get reportPersonSend;

  /// No description provided for @reportPersonSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent to the administrator.'**
  String get reportPersonSent;

  /// No description provided for @reportPersonAlready.
  ///
  /// In en, this message translates to:
  /// **'You already reported this person. The administrator has not decided yet.'**
  String get reportPersonAlready;

  /// No description provided for @reportPersonRefused.
  ///
  /// In en, this message translates to:
  /// **'The report was not accepted. Nothing was sent.'**
  String get reportPersonRefused;

  /// No description provided for @reportPersonFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm that the report was sent. Try again.'**
  String get reportPersonFailed;

  /// No description provided for @citizenReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports about citizens'**
  String get citizenReportsTitle;

  /// No description provided for @citizenReportsNone.
  ///
  /// In en, this message translates to:
  /// **'No open reports about citizens.'**
  String get citizenReportsNone;

  /// No description provided for @citizenReportsError.
  ///
  /// In en, this message translates to:
  /// **'These reports could not be loaded. Try again.'**
  String get citizenReportsError;

  /// No description provided for @citizenReportedBy.
  ///
  /// In en, this message translates to:
  /// **'Reported by {name}'**
  String citizenReportedBy(String name);

  /// No description provided for @citizenSuspendedName.
  ///
  /// In en, this message translates to:
  /// **'Suspended: {name}'**
  String citizenSuspendedName(String name);

  /// No description provided for @citizenSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend account'**
  String get citizenSuspend;

  /// No description provided for @citizenSuspendConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm suspension'**
  String get citizenSuspendConfirm;

  /// No description provided for @citizenSuspendWhat.
  ///
  /// In en, this message translates to:
  /// **'The account is switched off and phone sharing stops. Requests without an answer are cancelled. Accepted requests and cases stay, and those lawyers are told that the account is not active, not why. The suspended person reads your reason.'**
  String get citizenSuspendWhat;

  /// No description provided for @citizenSuspendWarning.
  ///
  /// In en, this message translates to:
  /// **'Do not name the person who reported in your reason.'**
  String get citizenSuspendWarning;

  /// No description provided for @citizenDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss report'**
  String get citizenDismiss;

  /// No description provided for @citizenConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get citizenConfirm;

  /// No description provided for @citizenReinstate.
  ///
  /// In en, this message translates to:
  /// **'Reinstate account'**
  String get citizenReinstate;

  /// No description provided for @citizenReinstateConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reinstate'**
  String get citizenReinstateConfirm;

  /// No description provided for @citizenReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get citizenReason;

  /// No description provided for @citizenReasonNeeded.
  ///
  /// In en, this message translates to:
  /// **'Write a reason.'**
  String get citizenReasonNeeded;

  /// No description provided for @citizenActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm that it was done. Check the list before trying again.'**
  String get citizenActionFailed;

  /// No description provided for @refusedBlocked.
  ///
  /// In en, this message translates to:
  /// **'This cannot be sent or shared between you and this person.'**
  String get refusedBlocked;

  /// No description provided for @refusedTerms.
  ///
  /// In en, this message translates to:
  /// **'Accept the terms of use first. Sign out and in again to see them.'**
  String get refusedTerms;

  /// No description provided for @refusedLimit.
  ///
  /// In en, this message translates to:
  /// **'You have reached the limit. Try again tomorrow.'**
  String get refusedLimit;

  /// No description provided for @profileNameLocked.
  ///
  /// In en, this message translates to:
  /// **'Not saved. Your name cannot be changed after a licence application. Put your name back and save again.'**
  String get profileNameLocked;

  /// No description provided for @lawyerGone.
  ///
  /// In en, this message translates to:
  /// **'This lawyer is not available in HaqSathi now.'**
  String get lawyerGone;

  /// No description provided for @lawyerGoneEnd.
  ///
  /// In en, this message translates to:
  /// **'You can end this request and ask another lawyer.'**
  String get lawyerGoneEnd;

  /// No description provided for @personGone.
  ///
  /// In en, this message translates to:
  /// **'This person\'s account is not active now.'**
  String get personGone;

  /// No description provided for @goneEndWhat.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get goneEndWhat;

  /// No description provided for @goneEndFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm whether the request has ended. Pull down to check.'**
  String get goneEndFailed;

  /// No description provided for @noticeLawyerGone.
  ///
  /// In en, this message translates to:
  /// **'A lawyer who accepted your request is not available in HaqSathi now.'**
  String get noticeLawyerGone;

  /// No description provided for @noticePersonGone.
  ///
  /// In en, this message translates to:
  /// **'The account of a person whose request you accepted is not active now.'**
  String get noticePersonGone;

  /// No description provided for @blockNobody.
  ///
  /// In en, this message translates to:
  /// **'There is nobody to block here now.'**
  String get blockNobody;

  /// No description provided for @goneEndKeeps.
  ///
  /// In en, this message translates to:
  /// **'Updates that were shared with you stay readable.'**
  String get goneEndKeeps;

  /// No description provided for @adminChoice.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get adminChoice;

  /// No description provided for @alreadySignIn.
  ///
  /// In en, this message translates to:
  /// **'Already registered? [Sign in]'**
  String get alreadySignIn;

  /// No description provided for @agreeByContinuing.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to\nthe [terms] and [privacy policy].'**
  String get agreeByContinuing;

  /// No description provided for @consentStep.
  ///
  /// In en, this message translates to:
  /// **'2 / 2'**
  String get consentStep;

  /// No description provided for @consentInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Legal Information Only'**
  String get consentInfoTitle;

  /// No description provided for @consentInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Articles of the Constitution and short summaries, not court rulings.'**
  String get consentInfoBody;

  /// No description provided for @consentLawyersTitle.
  ///
  /// In en, this message translates to:
  /// **'Bar-Verified Advocates'**
  String get consentLawyersTitle;

  /// No description provided for @consentLawyersBody.
  ///
  /// In en, this message translates to:
  /// **'Every license checked before appearing in search.'**
  String get consentLawyersBody;

  /// No description provided for @consentLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Zero-Storage GPS'**
  String get consentLocationTitle;

  /// No description provided for @consentLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Sort nearby lawyers locally'**
  String get consentLocationBody;

  /// No description provided for @consentEnter.
  ///
  /// In en, this message translates to:
  /// **'I Understand & Enter'**
  String get consentEnter;

  /// No description provided for @consentReadBoth.
  ///
  /// In en, this message translates to:
  /// **'By entering you accept the full [privacy text] and the [terms of use].'**
  String get consentReadBoth;

  /// No description provided for @consentReadPrivacy.
  ///
  /// In en, this message translates to:
  /// **'By entering you accept the full [privacy text].'**
  String get consentReadPrivacy;

  /// No description provided for @consentReadTerms.
  ///
  /// In en, this message translates to:
  /// **'By entering you accept the [terms of use].'**
  String get consentReadTerms;

  /// No description provided for @rightsHint.
  ///
  /// In en, this message translates to:
  /// **'Type or speak, for example: arrest'**
  String get rightsHint;

  /// No description provided for @rightsSpeak.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get rightsSpeak;

  /// No description provided for @rightsFind.
  ///
  /// In en, this message translates to:
  /// **'Find my rights'**
  String get rightsFind;

  /// No description provided for @rightsEmergency.
  ///
  /// In en, this message translates to:
  /// **'Police stopped or arrested someone?'**
  String get rightsEmergency;

  /// No description provided for @rightsEmergencyOpens.
  ///
  /// In en, this message translates to:
  /// **'Opens your rights, the family alert and the helplines'**
  String get rightsEmergencyOpens;

  /// No description provided for @rightsConstitution.
  ///
  /// In en, this message translates to:
  /// **'Constitution of Pakistan'**
  String get rightsConstitution;

  /// No description provided for @rightsReviewed.
  ///
  /// In en, this message translates to:
  /// **'Reviewed summary'**
  String get rightsReviewed;

  /// No description provided for @rightsNotReviewed.
  ///
  /// In en, this message translates to:
  /// **'Not reviewed yet'**
  String get rightsNotReviewed;

  /// No description provided for @rightsReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get rightsReadMore;

  /// No description provided for @rightsBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse by article'**
  String get rightsBrowse;

  /// No description provided for @rightsAskFirst.
  ///
  /// In en, this message translates to:
  /// **'Write or say what happened first.'**
  String get rightsAskFirst;

  /// No description provided for @rightsNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'This phone cannot turn speech into text. Write what happened, or use the microphone on your keyboard.'**
  String get rightsNoSpeech;

  /// No description provided for @rightsNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No article matches'**
  String get rightsNoMatch;

  /// No description provided for @rightsNoMatchHelp.
  ///
  /// In en, this message translates to:
  /// **'Try a shorter word, such as \"arrest\" or \"police\", or take a book from the shelf.'**
  String get rightsNoMatchHelp;

  /// No description provided for @rightsArticleTitle.
  ///
  /// In en, this message translates to:
  /// **'Article {number} · {title}'**
  String rightsArticleTitle(String number, String title);

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'Rights and the Emergency guide still work. Lawyer search needs internet.'**
  String get offlineBanner;

  /// No description provided for @offlineChip.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineChip;

  /// No description provided for @offlineStored.
  ///
  /// In en, this message translates to:
  /// **'Stored'**
  String get offlineStored;

  /// No description provided for @offlineReviewed.
  ///
  /// In en, this message translates to:
  /// **'Works offline · reviewed summary'**
  String get offlineReviewed;

  /// No description provided for @offlineNotReviewed.
  ///
  /// In en, this message translates to:
  /// **'Works offline · not reviewed yet'**
  String get offlineNotReviewed;

  /// No description provided for @offlineFindLawyer.
  ///
  /// In en, this message translates to:
  /// **'Find a lawyer (needs internet)'**
  String get offlineFindLawyer;

  /// No description provided for @offlineSync.
  ///
  /// In en, this message translates to:
  /// **'Your history and requests sync when you are back online.'**
  String get offlineSync;

  /// No description provided for @offlineWorks.
  ///
  /// In en, this message translates to:
  /// **'Works offline'**
  String get offlineWorks;

  /// No description provided for @offlineWorksArticles.
  ///
  /// In en, this message translates to:
  /// **'Articles 8 to 28 with simple summaries'**
  String get offlineWorksArticles;

  /// No description provided for @offlineWorksGuide.
  ///
  /// In en, this message translates to:
  /// **'Emergency guide and family alert'**
  String get offlineWorksGuide;

  /// No description provided for @offlineWorksHistory.
  ///
  /// In en, this message translates to:
  /// **'Your saved history'**
  String get offlineWorksHistory;

  /// No description provided for @offlineNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs internet'**
  String get offlineNeeds;

  /// No description provided for @offlineNeedsLawyers.
  ///
  /// In en, this message translates to:
  /// **'Lawyer search and requests'**
  String get offlineNeedsLawyers;

  /// No description provided for @offlineNeedsUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates on your case'**
  String get offlineNeedsUpdates;

  /// No description provided for @guideSmsTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Location SMS Alert'**
  String get guideSmsTitle;

  /// No description provided for @guideContact.
  ///
  /// In en, this message translates to:
  /// **'Emergency Contact'**
  String get guideContact;

  /// No description provided for @guideSendWithPlace.
  ///
  /// In en, this message translates to:
  /// **'Open Pre-Filled SMS + GPS Pin'**
  String get guideSendWithPlace;

  /// No description provided for @guideSend.
  ///
  /// In en, this message translates to:
  /// **'Open Pre-Filled SMS'**
  String get guideSend;

  /// No description provided for @guideLocating.
  ///
  /// In en, this message translates to:
  /// **'Finding your location…'**
  String get guideLocating;

  /// No description provided for @guideNoPlaceOff.
  ///
  /// In en, this message translates to:
  /// **'The SMS has no location, because location is off on this phone.'**
  String get guideNoPlaceOff;

  /// No description provided for @guideNoPlaceDenied.
  ///
  /// In en, this message translates to:
  /// **'The SMS has no location, because the app may not use it.'**
  String get guideNoPlaceDenied;

  /// No description provided for @guideNoPlaceFound.
  ///
  /// In en, this message translates to:
  /// **'The SMS has no location, because the phone did not find it in time.'**
  String get guideNoPlaceFound;

  /// No description provided for @guideFamilyNumber.
  ///
  /// In en, this message translates to:
  /// **'A family member\'s number'**
  String get guideFamilyNumber;

  /// No description provided for @guideSaveContact.
  ///
  /// In en, this message translates to:
  /// **'No emergency contact is saved. [Save one in My Profile]'**
  String get guideSaveContact;

  /// No description provided for @guideHelplines.
  ///
  /// In en, this message translates to:
  /// **'Verified Legal Aid Helplines'**
  String get guideHelplines;

  /// No description provided for @guideCall.
  ///
  /// In en, this message translates to:
  /// **'Call {number}'**
  String guideCall(String number);

  /// No description provided for @guideDraft.
  ///
  /// In en, this message translates to:
  /// **'These steps are a draft, not yet legally reviewed.'**
  String get guideDraft;

  /// No description provided for @guideRights.
  ///
  /// In en, this message translates to:
  /// **'Your rights'**
  String get guideRights;

  /// No description provided for @guideAvoid.
  ///
  /// In en, this message translates to:
  /// **'What to avoid'**
  String get guideAvoid;

  /// No description provided for @emergencyFamilyPlace.
  ///
  /// In en, this message translates to:
  /// **'I am here: {link}'**
  String emergencyFamilyPlace(String link);

  /// No description provided for @directoryLoadingNote.
  ///
  /// In en, this message translates to:
  /// **'This usually takes a few seconds. You can still read your rights while you wait.'**
  String get directoryLoadingNote;

  /// No description provided for @directoryNobody.
  ///
  /// In en, this message translates to:
  /// **'No lawyers have joined yet.'**
  String get directoryNobody;

  /// No description provided for @discoverCategories.
  ///
  /// In en, this message translates to:
  /// **'Top categories'**
  String get discoverCategories;

  /// No description provided for @discoverNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby lawyers'**
  String get discoverNearby;

  /// No description provided for @discoverTop.
  ///
  /// In en, this message translates to:
  /// **'Top lawyers'**
  String get discoverTop;

  /// No description provided for @discoverRights.
  ///
  /// In en, this message translates to:
  /// **'Rights'**
  String get discoverRights;

  /// No description provided for @nearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby Lawyers'**
  String get nearbyTitle;

  /// No description provided for @nearbyMe.
  ///
  /// In en, this message translates to:
  /// **'Near Me (GPS)'**
  String get nearbyMe;

  /// No description provided for @nearbyLocating.
  ///
  /// In en, this message translates to:
  /// **'Finding you…'**
  String get nearbyLocating;

  /// No description provided for @nearbyCity.
  ///
  /// In en, this message translates to:
  /// **'City: {city}'**
  String nearbyCity(String city);

  /// No description provided for @nearbyAllCities.
  ///
  /// In en, this message translates to:
  /// **'All cities'**
  String get nearbyAllCities;

  /// No description provided for @nearbyChooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose a city'**
  String get nearbyChooseCity;

  /// No description provided for @nearbyOtherCities.
  ///
  /// In en, this message translates to:
  /// **'Lawyers in other cities'**
  String get nearbyOtherCities;

  /// No description provided for @nearbyNote.
  ///
  /// In en, this message translates to:
  /// **'Not sure which lawyer you need? Browse by category or [filter by fee, language and distance].'**
  String get nearbyNote;

  /// No description provided for @nearbyBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse categories'**
  String get nearbyBrowse;

  /// No description provided for @nearbyPopular.
  ///
  /// In en, this message translates to:
  /// **'Popular categories'**
  String get nearbyPopular;

  /// No description provided for @nearbyMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get nearbyMore;

  /// No description provided for @nearbyNoPlace.
  ///
  /// In en, this message translates to:
  /// **'The phone did not find its location. Try again, or choose a city.'**
  String get nearbyNoPlace;

  /// No description provided for @distanceKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String distanceKm(String km);

  /// No description provided for @distanceAbout.
  ///
  /// In en, this message translates to:
  /// **'about {km} km'**
  String distanceAbout(String km);

  /// No description provided for @distanceAway.
  ///
  /// In en, this message translates to:
  /// **'{distance} away'**
  String distanceAway(String distance);

  /// No description provided for @yearsExperience.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, =1{1 yr exp} other{{years} yrs exp}}'**
  String yearsExperience(int years);

  /// No description provided for @yearsShort.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, =1{1 yr} other{{years} yrs}}'**
  String yearsShort(int years);

  /// No description provided for @freeCases.
  ///
  /// In en, this message translates to:
  /// **'Free cases'**
  String get freeCases;

  /// No description provided for @ratingNone.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get ratingNone;

  /// No description provided for @ratingSpoken.
  ///
  /// In en, this message translates to:
  /// **'{average} of 5 stars, {count} ratings'**
  String ratingSpoken(String average, int count);

  /// No description provided for @lawyerSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send Request'**
  String get lawyerSendRequest;

  /// No description provided for @lawyerReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get lawyerReport;

  /// No description provided for @filterDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get filterDistance;

  /// No description provided for @filterAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get filterAny;

  /// No description provided for @filterFee.
  ///
  /// In en, this message translates to:
  /// **'Consultation fee'**
  String get filterFee;

  /// No description provided for @filterFeeUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to Rs. {amount}'**
  String filterFeeUpTo(String amount);

  /// No description provided for @filterFeeAny.
  ///
  /// In en, this message translates to:
  /// **'Any fee'**
  String get filterFeeAny;

  /// No description provided for @filterRating.
  ///
  /// In en, this message translates to:
  /// **'Minimum rating'**
  String get filterRating;

  /// No description provided for @filterRatingFrom.
  ///
  /// In en, this message translates to:
  /// **'{rating}+ stars'**
  String filterRatingFrom(String rating);

  /// No description provided for @filterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get filterCategory;

  /// No description provided for @filterLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get filterLanguage;

  /// No description provided for @filterAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available now'**
  String get filterAvailable;

  /// No description provided for @filterMatches.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No lawyer matches} =1{1 lawyer matches} other{{count} lawyers match}}'**
  String filterMatches(int count);

  /// No description provided for @filterSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved filters'**
  String get filterSaved;

  /// No description provided for @filterSavedNone.
  ///
  /// In en, this message translates to:
  /// **'The last filters you apply are kept here, on this phone.'**
  String get filterSavedNone;

  /// No description provided for @placeOffChip.
  ///
  /// In en, this message translates to:
  /// **'No GPS'**
  String get placeOffChip;

  /// No description provided for @placeOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Location\nis off'**
  String get placeOffTitle;

  /// No description provided for @placeOffText.
  ///
  /// In en, this message translates to:
  /// **'Choose a city to see lawyers, or turn on location to sort by distance. Your location is never saved.'**
  String get placeOffText;

  /// No description provided for @placeOffTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on location'**
  String get placeOffTurnOn;

  /// No description provided for @placeOffContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue with city'**
  String get placeOffContinue;

  /// No description provided for @placeOffNote.
  ///
  /// In en, this message translates to:
  /// **'Your exact location is used only to sort lawyers by distance. It is never saved.'**
  String get placeOffNote;

  /// No description provided for @placeOffHow.
  ///
  /// In en, this message translates to:
  /// **'How distance sorting works'**
  String get placeOffHow;

  /// No description provided for @placeOffNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest lawyers appear first'**
  String get placeOffNearest;

  /// No description provided for @placeOffChange.
  ///
  /// In en, this message translates to:
  /// **'You can change the city any time'**
  String get placeOffChange;

  /// No description provided for @placeOffRights.
  ///
  /// In en, this message translates to:
  /// **'Turning location off never blocks you from reading your rights'**
  String get placeOffRights;

  /// No description provided for @filterAlsoBusy.
  ///
  /// In en, this message translates to:
  /// **'Also unavailable'**
  String get filterAlsoBusy;

  /// No description provided for @discoverNoName.
  ///
  /// In en, this message translates to:
  /// **'No lawyer has this name.'**
  String get discoverNoName;

  /// No description provided for @portfolioAreas.
  ///
  /// In en, this message translates to:
  /// **'Practice areas'**
  String get portfolioAreas;

  /// No description provided for @portfolioCases.
  ///
  /// In en, this message translates to:
  /// **'Cases handled'**
  String get portfolioCases;

  /// No description provided for @feeFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get feeFree;

  /// No description provided for @requestStep.
  ///
  /// In en, this message translates to:
  /// **'Step 1 of 1'**
  String get requestStep;

  /// No description provided for @requestPurpose.
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get requestPurpose;

  /// No description provided for @requestConsultation.
  ///
  /// In en, this message translates to:
  /// **'Just a consultation'**
  String get requestConsultation;

  /// No description provided for @requestDescribe.
  ///
  /// In en, this message translates to:
  /// **'Describe your question'**
  String get requestDescribe;

  /// No description provided for @requestRights.
  ///
  /// In en, this message translates to:
  /// **'Matched rights (optional)'**
  String get requestRights;

  /// No description provided for @requestSharePhone.
  ///
  /// In en, this message translates to:
  /// **'Share my phone number if the lawyer accepts'**
  String get requestSharePhone;

  /// No description provided for @requestPhone.
  ///
  /// In en, this message translates to:
  /// **'Your phone number'**
  String get requestPhone;

  /// No description provided for @requestPhoneSaved.
  ///
  /// In en, this message translates to:
  /// **'It is saved in My Profile.'**
  String get requestPhoneSaved;

  /// No description provided for @requestPhoneWrong.
  ///
  /// In en, this message translates to:
  /// **'Enter a phone number with digits only.'**
  String get requestPhoneWrong;

  /// No description provided for @requestSeesShared.
  ///
  /// In en, this message translates to:
  /// **'The lawyer sees your name, city, description and the matched articles. Your number stays hidden until they accept.'**
  String get requestSeesShared;

  /// No description provided for @requestSeesHidden.
  ///
  /// In en, this message translates to:
  /// **'The lawyer sees your name, city, description and the matched articles. Your number stays hidden unless you share it later.'**
  String get requestSeesHidden;

  /// No description provided for @requestNotAdvice.
  ///
  /// In en, this message translates to:
  /// **'Information, not legal advice.'**
  String get requestNotAdvice;

  /// No description provided for @nextSteps.
  ///
  /// In en, this message translates to:
  /// **'What happens next'**
  String get nextSteps;

  /// No description provided for @stepReceives.
  ///
  /// In en, this message translates to:
  /// **'The lawyer receives your request.'**
  String get stepReceives;

  /// No description provided for @stepAccepts.
  ///
  /// In en, this message translates to:
  /// **'If they accept and share their number, you can call them and share documents.'**
  String get stepAccepts;

  /// No description provided for @stepDetails.
  ///
  /// In en, this message translates to:
  /// **'Then you can send more details any time.'**
  String get stepDetails;

  /// No description provided for @stepReviews.
  ///
  /// In en, this message translates to:
  /// **'The lawyer reviews your request.'**
  String get stepReviews;

  /// No description provided for @stepCalls.
  ///
  /// In en, this message translates to:
  /// **'If they accept and share their number, you can call them.'**
  String get stepCalls;

  /// No description provided for @stepDocuments.
  ///
  /// In en, this message translates to:
  /// **'You can share documents through WhatsApp or email.'**
  String get stepDocuments;

  /// No description provided for @sentTitle.
  ///
  /// In en, this message translates to:
  /// **'Request Sent'**
  String get sentTitle;

  /// No description provided for @sentHeading.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get sentHeading;

  /// No description provided for @sentChip.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sentChip;

  /// No description provided for @sentText.
  ///
  /// In en, this message translates to:
  /// **'{name} will review it. You will see the status in History.'**
  String sentText(String name);

  /// No description provided for @sentSomebody.
  ///
  /// In en, this message translates to:
  /// **'The lawyer'**
  String get sentSomebody;

  /// No description provided for @sentStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get sentStatus;

  /// No description provided for @sentPhoneAccepted.
  ///
  /// In en, this message translates to:
  /// **'Hidden until accepted'**
  String get sentPhoneAccepted;

  /// No description provided for @sentPhoneLater.
  ///
  /// In en, this message translates to:
  /// **'Hidden until you share it'**
  String get sentPhoneLater;

  /// No description provided for @sentHistory.
  ///
  /// In en, this message translates to:
  /// **'View in History'**
  String get sentHistory;

  /// No description provided for @sentBack.
  ///
  /// In en, this message translates to:
  /// **'Back to lawyers'**
  String get sentBack;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report Lawyer'**
  String get reportTitle;

  /// No description provided for @reportToAdmin.
  ///
  /// In en, this message translates to:
  /// **'To Admin'**
  String get reportToAdmin;

  /// No description provided for @reportWhat.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get reportWhat;

  /// No description provided for @reportNote.
  ///
  /// In en, this message translates to:
  /// **'Your report goes to the admin for review. Reports are handled in the Reports tab of the admin console.'**
  String get reportNote;

  /// No description provided for @reportSend.
  ///
  /// In en, this message translates to:
  /// **'Send to Admin'**
  String get reportSend;

  /// No description provided for @reportStepReviews.
  ///
  /// In en, this message translates to:
  /// **'The admin reviews your report.'**
  String get reportStepReviews;

  /// No description provided for @reportStepDecides.
  ///
  /// In en, this message translates to:
  /// **'The admin can dismiss it or suspend the lawyer.'**
  String get reportStepDecides;

  /// No description provided for @reportStepFlags.
  ///
  /// In en, this message translates to:
  /// **'Repeated reports about a lawyer are flagged.'**
  String get reportStepFlags;

  /// No description provided for @requestView.
  ///
  /// In en, this message translates to:
  /// **'View your request'**
  String get requestView;

  /// No description provided for @requestOpen.
  ///
  /// In en, this message translates to:
  /// **'You already have an open request to this lawyer.'**
  String get requestOpen;

  /// No description provided for @requestPhoneNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your phone number could not be saved, so nothing was sent. Please try again.'**
  String get requestPhoneNotSaved;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'My Cases & History'**
  String get historyTitle;

  /// No description provided for @historyNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Your requests, cases and saved questions will appear here.'**
  String get historyNothing;

  /// No description provided for @historyFailed.
  ///
  /// In en, this message translates to:
  /// **'Your requests and cases could not be loaded.'**
  String get historyFailed;

  /// No description provided for @historyLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest update:'**
  String get historyLatest;

  /// No description provided for @historyUpdates.
  ///
  /// In en, this message translates to:
  /// **'All updates'**
  String get historyUpdates;

  /// No description provided for @historyProgress.
  ///
  /// In en, this message translates to:
  /// **'Case progress'**
  String get historyProgress;

  /// No description provided for @historyNotShared.
  ///
  /// In en, this message translates to:
  /// **'The lawyer stopped sharing this case. You see what was shared before.'**
  String get historyNotShared;

  /// No description provided for @historyNotListed.
  ///
  /// In en, this message translates to:
  /// **'Lawyer not listed now'**
  String get historyNotListed;

  /// No description provided for @historyDates.
  ///
  /// In en, this message translates to:
  /// **'Upcoming dates'**
  String get historyDates;

  /// No description provided for @historyHearing.
  ///
  /// In en, this message translates to:
  /// **'Hearing · {title}'**
  String historyHearing(String title);

  /// No description provided for @historyDocuments.
  ///
  /// In en, this message translates to:
  /// **'Send documents to your lawyer through WhatsApp or email. HaqSathi does not store them.'**
  String get historyDocuments;

  /// No description provided for @historyHelp.
  ///
  /// In en, this message translates to:
  /// **'Need more help?'**
  String get historyHelp;

  /// No description provided for @historyHelpAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask a new question in Ask Rights'**
  String get historyHelpAsk;

  /// No description provided for @historyHelpLawyer.
  ///
  /// In en, this message translates to:
  /// **'Find another lawyer in the Lawyers tab'**
  String get historyHelpLawyer;

  /// No description provided for @statusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get statusAccepted;

  /// No description provided for @statusDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get statusDeclined;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @purposeEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get purposeEmergency;

  /// No description provided for @purposeLegalIssue.
  ///
  /// In en, this message translates to:
  /// **'Legal issue'**
  String get purposeLegalIssue;

  /// No description provided for @purposeConsultation.
  ///
  /// In en, this message translates to:
  /// **'Consultation'**
  String get purposeConsultation;

  /// No description provided for @requestMine.
  ///
  /// In en, this message translates to:
  /// **'My request'**
  String get requestMine;

  /// No description provided for @requestWaiting.
  ///
  /// In en, this message translates to:
  /// **'No answer after 3 days: you can ask another lawyer.'**
  String get requestWaiting;

  /// No description provided for @requestFindOther.
  ///
  /// In en, this message translates to:
  /// **'Find another lawyer'**
  String get requestFindOther;

  /// No description provided for @requestCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get requestCancel;

  /// No description provided for @requestCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this request?'**
  String get requestCancelTitle;

  /// No description provided for @requestCancelWhat.
  ///
  /// In en, this message translates to:
  /// **'The lawyer will be told. This cannot be undone.'**
  String get requestCancelWhat;

  /// No description provided for @requestCancelKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get requestCancelKeep;

  /// No description provided for @requestCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm that the request was cancelled. Pull down to check.'**
  String get requestCancelFailed;

  /// No description provided for @callLawyer.
  ///
  /// In en, this message translates to:
  /// **'Call Lawyer'**
  String get callLawyer;

  /// No description provided for @callCitizen.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callCitizen;

  /// No description provided for @callFailed.
  ///
  /// In en, this message translates to:
  /// **'The phone app could not be opened. Dial {number} yourself.'**
  String callFailed(String number);

  /// No description provided for @whatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsApp;

  /// No description provided for @whatsAppFailed.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp could not be opened.'**
  String get whatsAppFailed;

  /// No description provided for @phoneLawyerHidden.
  ///
  /// In en, this message translates to:
  /// **'The lawyer has not shared a phone number yet.'**
  String get phoneLawyerHidden;

  /// No description provided for @phoneCitizenHidden.
  ///
  /// In en, this message translates to:
  /// **'The citizen has not shared a phone number yet.'**
  String get phoneCitizenHidden;

  /// No description provided for @phoneCannot.
  ///
  /// In en, this message translates to:
  /// **'Phone numbers cannot be shared on this request now.'**
  String get phoneCannot;

  /// No description provided for @phoneFailed.
  ///
  /// In en, this message translates to:
  /// **'Phone sharing could not be loaded.'**
  String get phoneFailed;

  /// No description provided for @phoneUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm whether your number is shared.'**
  String get phoneUnconfirmed;

  /// No description provided for @phoneNotChanged.
  ///
  /// In en, this message translates to:
  /// **'Not changed. Please try again.'**
  String get phoneNotChanged;

  /// No description provided for @phoneShare.
  ///
  /// In en, this message translates to:
  /// **'Share my phone number'**
  String get phoneShare;

  /// No description provided for @phoneShareCitizen.
  ///
  /// In en, this message translates to:
  /// **'Share my phone number with this citizen'**
  String get phoneShareCitizen;

  /// No description provided for @phoneStop.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing my phone number'**
  String get phoneStop;

  /// No description provided for @phoneAdd.
  ///
  /// In en, this message translates to:
  /// **'Add my phone number'**
  String get phoneAdd;

  /// No description provided for @phoneAddFirst.
  ///
  /// In en, this message translates to:
  /// **'[Save your phone number] in your profile first.'**
  String get phoneAddFirst;

  /// No description provided for @phoneShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share your phone number?'**
  String get phoneShareTitle;

  /// No description provided for @phoneShareLawyerSees.
  ///
  /// In en, this message translates to:
  /// **'Only this lawyer can see it, for this request only. You can stop at any time, and it stops when the request ends. The lawyer may have saved it by then.'**
  String get phoneShareLawyerSees;

  /// No description provided for @phoneShareCitizenSees.
  ///
  /// In en, this message translates to:
  /// **'Only this citizen can see it, for this request only. You can stop at any time, and it stops when the request ends. The citizen may have saved it by then.'**
  String get phoneShareCitizenSees;

  /// No description provided for @phoneShareYes.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get phoneShareYes;

  /// No description provided for @endUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm whether the request has ended.'**
  String get endUnconfirmed;

  /// No description provided for @endNotDone.
  ///
  /// In en, this message translates to:
  /// **'Not ended. Please try again.'**
  String get endNotDone;

  /// No description provided for @shareFile.
  ///
  /// In en, this message translates to:
  /// **'Share PDF / FIR via Phone Share Sheet'**
  String get shareFile;

  /// No description provided for @shareFileFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be shared.'**
  String get shareFileFailed;

  /// No description provided for @rateLawyer.
  ///
  /// In en, this message translates to:
  /// **'Rate this lawyer'**
  String get rateLawyer;

  /// No description provided for @rateNote.
  ///
  /// In en, this message translates to:
  /// **'You can rate each lawyer once. Everyone sees the average, never your name.'**
  String get rateNote;

  /// No description provided for @rateStars.
  ///
  /// In en, this message translates to:
  /// **'{stars, plural, =1{1 star} other{{stars} stars}}'**
  String rateStars(int stars);

  /// No description provided for @rateSend.
  ///
  /// In en, this message translates to:
  /// **'Send rating'**
  String get rateSend;

  /// No description provided for @rateDone.
  ///
  /// In en, this message translates to:
  /// **'Thank you. You gave {stars} of 5 stars.'**
  String rateDone(int stars);

  /// No description provided for @rateAlready.
  ///
  /// In en, this message translates to:
  /// **'You have rated this lawyer already.'**
  String get rateAlready;

  /// No description provided for @rateRefused.
  ///
  /// In en, this message translates to:
  /// **'This lawyer cannot be rated now. Nothing was saved.'**
  String get rateRefused;

  /// No description provided for @rateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm your rating. Check your internet and try again.'**
  String get rateFailed;

  /// No description provided for @questionSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved question'**
  String get questionSaved;

  /// No description provided for @questionWaits.
  ///
  /// In en, this message translates to:
  /// **'Only on this phone, until there is internet.'**
  String get questionWaits;

  /// No description provided for @questionsAll.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} questions'**
  String questionsAll(int count);

  /// No description provided for @questionsFailed.
  ///
  /// In en, this message translates to:
  /// **'Your saved questions could not be loaded.'**
  String get questionsFailed;

  /// No description provided for @profileChangeName.
  ///
  /// In en, this message translates to:
  /// **'Change my name'**
  String get profileChangeName;

  /// No description provided for @profileStored.
  ///
  /// In en, this message translates to:
  /// **'Stored: your questions and lawyer requests. Not stored: your location.'**
  String get profileStored;

  /// No description provided for @historyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete my history'**
  String get historyDelete;

  /// No description provided for @historyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your history?'**
  String get historyDeleteTitle;

  /// No description provided for @historyDeleteWhat.
  ///
  /// In en, this message translates to:
  /// **'This deletes every question you asked, from your account and from this phone. Your requests and cases stay. It cannot be undone.'**
  String get historyDeleteWhat;

  /// No description provided for @historyDeleteYes.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get historyDeleteYes;

  /// No description provided for @historyDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your questions were deleted.'**
  String get historyDeleted;

  /// No description provided for @historyNotDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your questions could not be deleted. Check your internet and try again.'**
  String get historyNotDeleted;

  /// No description provided for @settingsMore.
  ///
  /// In en, this message translates to:
  /// **'More settings'**
  String get settingsMore;

  /// No description provided for @noticesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notices'**
  String get noticesTitle;

  /// No description provided for @noticesNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing new} other{{count} new}}'**
  String noticesNew(int count);

  /// No description provided for @activityTitle.
  ///
  /// In en, this message translates to:
  /// **'Your activity'**
  String get activityTitle;

  /// No description provided for @activityCounts.
  ///
  /// In en, this message translates to:
  /// **'Requests: {requests} · Shared cases: {cases}'**
  String activityCounts(int requests, int cases);

  /// No description provided for @applicationNone.
  ///
  /// In en, this message translates to:
  /// **'Not applied yet'**
  String get applicationNone;

  /// No description provided for @applicationPending.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get applicationPending;

  /// No description provided for @applicationRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get applicationRejected;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @notLoaded.
  ///
  /// In en, this message translates to:
  /// **'Could not load'**
  String get notLoaded;

  /// No description provided for @voiceNoteForClient.
  ///
  /// In en, this message translates to:
  /// **'Voice note for the client'**
  String get voiceNoteForClient;

  /// No description provided for @voiceNoteFromLawyer.
  ///
  /// In en, this message translates to:
  /// **'Voice note from your lawyer'**
  String get voiceNoteFromLawyer;

  /// No description provided for @voiceNoteAdd.
  ///
  /// In en, this message translates to:
  /// **'Record a voice note for the client, up to 1 minute'**
  String get voiceNoteAdd;

  /// No description provided for @voiceNoteRecord.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get voiceNoteRecord;

  /// No description provided for @voiceNoteRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get voiceNoteRecording;

  /// No description provided for @voiceNoteStop.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get voiceNoteStop;

  /// No description provided for @voiceNotePlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get voiceNotePlay;

  /// No description provided for @voiceNoteStopPlaying.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get voiceNoteStopPlaying;

  /// No description provided for @voiceNoteRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get voiceNoteRemove;

  /// No description provided for @voiceNoteShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get voiceNoteShared;

  /// No description provided for @voiceNoteShare.
  ///
  /// In en, this message translates to:
  /// **'Share with the client'**
  String get voiceNoteShare;

  /// No description provided for @voiceNoteMenuAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a voice note'**
  String get voiceNoteMenuAdd;

  /// No description provided for @voiceNoteMenuRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the voice note'**
  String get voiceNoteMenuRemove;

  /// No description provided for @voiceNoteRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the voice note?'**
  String get voiceNoteRemoveTitle;

  /// No description provided for @voiceNoteRemoveWhat.
  ///
  /// In en, this message translates to:
  /// **'The client can no longer play it.'**
  String get voiceNoteRemoveWhat;

  /// No description provided for @voiceNoteDenied.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi may not use the microphone. Allow it in the phone\'s settings to record.'**
  String get voiceNoteDenied;

  /// No description provided for @voiceNoteNoRecording.
  ///
  /// In en, this message translates to:
  /// **'The phone could not record. Please try again.'**
  String get voiceNoteNoRecording;

  /// No description provided for @voiceNoteNoSound.
  ///
  /// In en, this message translates to:
  /// **'The voice note could not be played. Check your connection and try again.'**
  String get voiceNoteNoSound;

  /// No description provided for @voiceNoteNotDone.
  ///
  /// In en, this message translates to:
  /// **'Not done. Check your connection and try again.'**
  String get voiceNoteNotDone;

  /// No description provided for @voiceNoteNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The case is saved, but the voice note is not. Add it from the menu of the case.'**
  String get voiceNoteNotSaved;

  /// No description provided for @dayToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dayToday;

  /// No description provided for @dayTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get dayTomorrow;

  /// No description provided for @dayYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dayYesterday;

  /// No description provided for @verifiedAdvocate.
  ///
  /// In en, this message translates to:
  /// **'Verified Advocate'**
  String get verifiedAdvocate;

  /// No description provided for @requestsNewCount.
  ///
  /// In en, this message translates to:
  /// **'{count} New'**
  String requestsNewCount(int count);

  /// No description provided for @requestsFilterNew.
  ///
  /// In en, this message translates to:
  /// **'New ({count})'**
  String requestsFilterNew(int count);

  /// No description provided for @requestsFilterAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted ({count})'**
  String requestsFilterAccepted(int count);

  /// No description provided for @requestsFilterDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined ({count})'**
  String requestsFilterDeclined(int count);

  /// No description provided for @requestsNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get requestsNew;

  /// No description provided for @requestsAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get requestsAccepted;

  /// No description provided for @requestsDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get requestsDeclined;

  /// No description provided for @requestsGetMore.
  ///
  /// In en, this message translates to:
  /// **'Get more requests'**
  String get requestsGetMore;

  /// No description provided for @requestsOpenNote.
  ///
  /// In en, this message translates to:
  /// **'Open a request to see the situation and the articles the citizen matched.'**
  String get requestsOpenNote;

  /// No description provided for @requestCitizen.
  ///
  /// In en, this message translates to:
  /// **'Citizen'**
  String get requestCitizen;

  /// No description provided for @casesTitle.
  ///
  /// In en, this message translates to:
  /// **'My Cases'**
  String get casesTitle;

  /// No description provided for @casesNew.
  ///
  /// In en, this message translates to:
  /// **'New Case'**
  String get casesNew;

  /// No description provided for @casesNote.
  ///
  /// In en, this message translates to:
  /// **'Updates marked Visible to client are shared with the client you notified.'**
  String get casesNote;

  /// No description provided for @caseClient.
  ///
  /// In en, this message translates to:
  /// **'Client: {name}'**
  String caseClient(String name);

  /// No description provided for @caseClose.
  ///
  /// In en, this message translates to:
  /// **'Close case'**
  String get caseClose;

  /// No description provided for @caseMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to {stage}'**
  String caseMoveTo(String stage);

  /// No description provided for @caseUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Case Update'**
  String get caseUpdateTitle;

  /// No description provided for @caseUpdateHint.
  ///
  /// In en, this message translates to:
  /// **'Adjourned to 12 Dec · Bring FIR copy'**
  String get caseUpdateHint;

  /// No description provided for @caseUpdateFor.
  ///
  /// In en, this message translates to:
  /// **'Case'**
  String get caseUpdateFor;

  /// No description provided for @caseUpdateNotify.
  ///
  /// In en, this message translates to:
  /// **'Notify client automatically'**
  String get caseUpdateNotify;

  /// No description provided for @caseReminderOn.
  ///
  /// In en, this message translates to:
  /// **'Remind me 1 day before'**
  String get caseReminderOn;

  /// No description provided for @caseReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Remove the reminder'**
  String get caseReminderOff;

  /// No description provided for @requestOpenIt.
  ///
  /// In en, this message translates to:
  /// **'Open the request'**
  String get requestOpenIt;

  /// No description provided for @caseTitle.
  ///
  /// In en, this message translates to:
  /// **'Case title'**
  String get caseTitle;

  /// No description provided for @caseClientName.
  ///
  /// In en, this message translates to:
  /// **'Client name'**
  String get caseClientName;

  /// No description provided for @caseCourt.
  ///
  /// In en, this message translates to:
  /// **'Court / place'**
  String get caseCourt;

  /// No description provided for @caseType.
  ///
  /// In en, this message translates to:
  /// **'Case type'**
  String get caseType;

  /// No description provided for @caseDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get caseDate;

  /// No description provided for @caseTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get caseTime;

  /// No description provided for @caseDateChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get caseDateChoose;

  /// No description provided for @caseTimeChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get caseTimeChoose;

  /// No description provided for @caseRemind.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get caseRemind;

  /// No description provided for @caseRemindNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get caseRemindNone;

  /// No description provided for @caseRemindDay.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get caseRemindDay;

  /// No description provided for @caseFee.
  ///
  /// In en, this message translates to:
  /// **'Fee (Rs.)'**
  String get caseFee;

  /// No description provided for @casePayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get casePayment;

  /// No description provided for @casePrivateNotes.
  ///
  /// In en, this message translates to:
  /// **'Private notes (only you can see)'**
  String get casePrivateNotes;

  /// No description provided for @caseNotify.
  ///
  /// In en, this message translates to:
  /// **'Notify client'**
  String get caseNotify;

  /// No description provided for @caseNotifyNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get caseNotifyNobody;

  /// No description provided for @caseNotifyPerson.
  ///
  /// In en, this message translates to:
  /// **'{name} (accepted request)'**
  String caseNotifyPerson(String name);

  /// No description provided for @caseNotifyClient.
  ///
  /// In en, this message translates to:
  /// **'The client of this request'**
  String get caseNotifyClient;

  /// No description provided for @caseNotifyNoRequest.
  ///
  /// In en, this message translates to:
  /// **'Only a case made from an accepted request can be shared.'**
  String get caseNotifyNoRequest;

  /// No description provided for @caseNotifyVoice.
  ///
  /// In en, this message translates to:
  /// **'Choose who hears the voice note, or remove it.'**
  String get caseNotifyVoice;

  /// No description provided for @caseOnlyYou.
  ///
  /// In en, this message translates to:
  /// **'Only you will see this case. A client can only be chosen now, not later.'**
  String get caseOnlyYou;

  /// No description provided for @caseClientSees.
  ///
  /// In en, this message translates to:
  /// **'Only {name} will see the title, date, court, stage, shared updates and voice note. Private notes and fees stay with you.'**
  String caseClientSees(String name);

  /// No description provided for @caseSave.
  ///
  /// In en, this message translates to:
  /// **'Save Case'**
  String get caseSave;

  /// No description provided for @casePaidNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The case is saved, but not that the fee is paid. Use Mark Paid on the case.'**
  String get casePaidNotSaved;

  /// No description provided for @earningsMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get earningsMonth;

  /// No description provided for @earningsByArea.
  ///
  /// In en, this message translates to:
  /// **'Cases by practice area'**
  String get earningsByArea;

  /// No description provided for @earningsDonePending.
  ///
  /// In en, this message translates to:
  /// **'Done and pending'**
  String get earningsDonePending;

  /// No description provided for @earningsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get earningsCompleted;

  /// No description provided for @earningsPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get earningsPending;

  /// No description provided for @earningsTaken.
  ///
  /// In en, this message translates to:
  /// **'Free cases taken so far'**
  String get earningsTaken;

  /// No description provided for @casesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 case} other{{count} cases}}'**
  String casesCount(int count);

  /// No description provided for @earningsPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get earningsPayments;

  /// No description provided for @earningsMore.
  ///
  /// In en, this message translates to:
  /// **'Average fee and courts'**
  String get earningsMore;

  /// No description provided for @earningsNote.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi does not process payments. It shows only the fees you enter.'**
  String get earningsNote;

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get profileEdit;

  /// No description provided for @profileStopEditing.
  ///
  /// In en, this message translates to:
  /// **'Stop editing'**
  String get profileStopEditing;

  /// No description provided for @profileSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Profile Changes'**
  String get profileSaveChanges;

  /// No description provided for @profileCourtsAreas.
  ///
  /// In en, this message translates to:
  /// **'Courts & Practice Areas'**
  String get profileCourtsAreas;

  /// No description provided for @profileChamber.
  ///
  /// In en, this message translates to:
  /// **'Chamber & Office Hours'**
  String get profileChamber;

  /// No description provided for @profileOfficeHours.
  ///
  /// In en, this message translates to:
  /// **'Office hours'**
  String get profileOfficeHours;

  /// No description provided for @profileHoursHelp.
  ///
  /// In en, this message translates to:
  /// **'One line for each day, for example: Mon to Sat: 10 am to 5 pm'**
  String get profileHoursHelp;

  /// No description provided for @profileHighlightsHelp.
  ///
  /// In en, this message translates to:
  /// **'One line for each. Do not name clients.'**
  String get profileHighlightsHelp;

  /// No description provided for @profileCases.
  ///
  /// In en, this message translates to:
  /// **'Cases'**
  String get profileCases;

  /// No description provided for @profileFee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get profileFee;

  /// No description provided for @adminConsole.
  ///
  /// In en, this message translates to:
  /// **'Admin Console'**
  String get adminConsole;

  /// No description provided for @adminSuper.
  ///
  /// In en, this message translates to:
  /// **'Super Admin'**
  String get adminSuper;

  /// No description provided for @adminTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get adminTabOverview;

  /// No description provided for @adminTabLawyers.
  ///
  /// In en, this message translates to:
  /// **'Lawyers'**
  String get adminTabLawyers;

  /// No description provided for @adminTabReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get adminTabReports;

  /// No description provided for @adminTabContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get adminTabContent;

  /// No description provided for @adminFooter.
  ///
  /// In en, this message translates to:
  /// **'Verification & Governance'**
  String get adminFooter;

  /// No description provided for @adminQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions asked'**
  String get adminQuestions;

  /// No description provided for @adminQuestionsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get adminQuestionsTotal;

  /// No description provided for @adminQuestionsWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get adminQuestionsWeek;

  /// No description provided for @adminSearched.
  ///
  /// In en, this message translates to:
  /// **'Most searched articles (counts only)'**
  String get adminSearched;

  /// No description provided for @adminSearchedNone.
  ///
  /// In en, this message translates to:
  /// **'No article was found five times in the last 30 days.'**
  String get adminSearchedNone;

  /// No description provided for @adminArticle.
  ///
  /// In en, this message translates to:
  /// **'Article {number} ({title})'**
  String adminArticle(String number, String title);

  /// No description provided for @adminQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get adminQueue;

  /// No description provided for @adminVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify Advocate'**
  String get adminVerifyTitle;

  /// No description provided for @adminPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get adminPending;

  /// No description provided for @adminLicenseNo.
  ///
  /// In en, this message translates to:
  /// **'Bar License No.'**
  String get adminLicenseNo;

  /// No description provided for @adminCitySpecialty.
  ///
  /// In en, this message translates to:
  /// **'City & Specialty'**
  String get adminCitySpecialty;

  /// No description provided for @adminEducation.
  ///
  /// In en, this message translates to:
  /// **'Education & Enrolment'**
  String get adminEducation;

  /// No description provided for @adminNotGiven.
  ///
  /// In en, this message translates to:
  /// **'Not given'**
  String get adminNotGiven;

  /// No description provided for @adminBarCard.
  ///
  /// In en, this message translates to:
  /// **'Photo of the bar card'**
  String get adminBarCard;

  /// No description provided for @adminBarCardNone.
  ///
  /// In en, this message translates to:
  /// **'No photo of the bar card'**
  String get adminBarCardNone;

  /// No description provided for @adminView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get adminView;

  /// No description provided for @adminBarCardFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be loaded. Try again.'**
  String get adminBarCardFailed;

  /// No description provided for @adminDecision.
  ///
  /// In en, this message translates to:
  /// **'Verification Decision'**
  String get adminDecision;

  /// No description provided for @adminApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve & Publish Profile'**
  String get adminApprove;

  /// No description provided for @adminRejectHint.
  ///
  /// In en, this message translates to:
  /// **'If rejecting, enter reason for advocate...'**
  String get adminRejectHint;

  /// No description provided for @adminReject.
  ///
  /// In en, this message translates to:
  /// **'Reject with Reason'**
  String get adminReject;

  /// No description provided for @adminRejectMissing.
  ///
  /// In en, this message translates to:
  /// **'Write the reason first. The advocate reads it.'**
  String get adminRejectMissing;

  /// No description provided for @adminChecklist.
  ///
  /// In en, this message translates to:
  /// **'Review checklist'**
  String get adminChecklist;

  /// No description provided for @adminCheckLicense.
  ///
  /// In en, this message translates to:
  /// **'License number provided'**
  String get adminCheckLicense;

  /// No description provided for @adminCheckCouncil.
  ///
  /// In en, this message translates to:
  /// **'Bar council listing found'**
  String get adminCheckCouncil;

  /// No description provided for @adminCheckCity.
  ///
  /// In en, this message translates to:
  /// **'Courts and city match the profile'**
  String get adminCheckCity;

  /// No description provided for @adminCheckEducation.
  ///
  /// In en, this message translates to:
  /// **'Education details complete'**
  String get adminCheckEducation;

  /// No description provided for @adminCheckFirst.
  ///
  /// In en, this message translates to:
  /// **'Check the bar council\'s list and the city first, then tick both.'**
  String get adminCheckFirst;

  /// No description provided for @adminDecisions.
  ///
  /// In en, this message translates to:
  /// **'Recent decisions'**
  String get adminDecisions;

  /// No description provided for @adminDecisionsNone.
  ///
  /// In en, this message translates to:
  /// **'No decisions yet.'**
  String get adminDecisionsNone;

  /// No description provided for @adminApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get adminApproved;

  /// No description provided for @adminRejectedBecause.
  ///
  /// In en, this message translates to:
  /// **'Rejected: {reason}'**
  String adminRejectedBecause(String reason);

  /// No description provided for @adminOpenCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Open'**
  String adminOpenCount(int count);

  /// No description provided for @adminReportedByCitizen.
  ///
  /// In en, this message translates to:
  /// **'Reported by a citizen'**
  String get adminReportedByCitizen;

  /// No description provided for @adminFlagged.
  ///
  /// In en, this message translates to:
  /// **'Reported by {count} people'**
  String adminFlagged(int count);

  /// No description provided for @adminSummaryAudit.
  ///
  /// In en, this message translates to:
  /// **'Article Summary Audit'**
  String get adminSummaryAudit;

  /// No description provided for @adminSummaryCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {all} reviewed'**
  String adminSummaryCount(int done, int all);

  /// No description provided for @adminSummaryNone.
  ///
  /// In en, this message translates to:
  /// **'No reviewer is recorded yet.'**
  String get adminSummaryNone;

  /// No description provided for @adminSummaryBy.
  ///
  /// In en, this message translates to:
  /// **'Article {number}: reviewed by {name}, {date}'**
  String adminSummaryBy(String number, String name, String date);

  /// No description provided for @adminSummaryOpen.
  ///
  /// In en, this message translates to:
  /// **'Record a review'**
  String get adminSummaryOpen;

  /// No description provided for @adminActivityLog.
  ///
  /// In en, this message translates to:
  /// **'Recent Admin Activity Log'**
  String get adminActivityLog;

  /// No description provided for @adminRules.
  ///
  /// In en, this message translates to:
  /// **'Report rules'**
  String get adminRules;

  /// No description provided for @adminRuleFlag.
  ///
  /// In en, this message translates to:
  /// **'Three or more reports flag a lawyer in red'**
  String get adminRuleFlag;

  /// No description provided for @adminRuleLog.
  ///
  /// In en, this message translates to:
  /// **'Every action is added to the audit log'**
  String get adminRuleLog;

  /// No description provided for @adminClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed reports'**
  String get adminClosed;

  /// No description provided for @adminLogSummary.
  ///
  /// In en, this message translates to:
  /// **'Audit log summary'**
  String get adminLogSummary;

  /// No description provided for @adminApprovalsToday.
  ///
  /// In en, this message translates to:
  /// **'Approvals today'**
  String get adminApprovalsToday;

  /// No description provided for @adminRejectionsToday.
  ///
  /// In en, this message translates to:
  /// **'Rejections today'**
  String get adminRejectionsToday;

  /// No description provided for @adminSuspensionsWeek.
  ///
  /// In en, this message translates to:
  /// **'Suspensions this week'**
  String get adminSuspensionsWeek;

  /// No description provided for @adminHelplines.
  ///
  /// In en, this message translates to:
  /// **'Helplines'**
  String get adminHelplines;

  /// No description provided for @adminHelplineAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a helpline'**
  String get adminHelplineAdd;

  /// No description provided for @adminHelplineEdit.
  ///
  /// In en, this message translates to:
  /// **'Change the helpline'**
  String get adminHelplineEdit;

  /// No description provided for @adminHelplineRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get adminHelplineRemove;

  /// No description provided for @adminHelplineRemoveAsk.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}? The app no longer shows it on the Emergency Guide.'**
  String adminHelplineRemoveAsk(String name);

  /// No description provided for @adminHelplineNameEn.
  ///
  /// In en, this message translates to:
  /// **'Name in English'**
  String get adminHelplineNameEn;

  /// No description provided for @adminHelplineNameUr.
  ///
  /// In en, this message translates to:
  /// **'Name in Urdu'**
  String get adminHelplineNameUr;

  /// No description provided for @adminHelplinePhone.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get adminHelplinePhone;

  /// No description provided for @adminHelplineArea.
  ///
  /// In en, this message translates to:
  /// **'Where it answers'**
  String get adminHelplineArea;

  /// No description provided for @adminHelplineSource.
  ///
  /// In en, this message translates to:
  /// **'Official page (https://…)'**
  String get adminHelplineSource;

  /// No description provided for @adminHelplineNoteEn.
  ///
  /// In en, this message translates to:
  /// **'Note in English (optional)'**
  String get adminHelplineNoteEn;

  /// No description provided for @adminHelplineNoteUr.
  ///
  /// In en, this message translates to:
  /// **'Note in Urdu (optional)'**
  String get adminHelplineNoteUr;

  /// No description provided for @adminHelplineNotes.
  ///
  /// In en, this message translates to:
  /// **'Write the note in both languages or in none.'**
  String get adminHelplineNotes;

  /// No description provided for @adminFieldNeeded.
  ///
  /// In en, this message translates to:
  /// **'Fill in this field.'**
  String get adminFieldNeeded;

  /// No description provided for @adminPhoneWrong.
  ///
  /// In en, this message translates to:
  /// **'Only digits, spaces and hyphens, for example 1099.'**
  String get adminPhoneWrong;

  /// No description provided for @adminSourceWrong.
  ///
  /// In en, this message translates to:
  /// **'Give the address of the official page. It starts with https://'**
  String get adminSourceWrong;

  /// No description provided for @adminContentSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get adminContentSave;

  /// No description provided for @adminContentSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. Everybody sees it the next time they are online.'**
  String get adminContentSaved;

  /// No description provided for @adminContentInvalid.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this. Check the fields.'**
  String get adminContentInvalid;

  /// No description provided for @adminContentNotDone.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed. Check your connection and look at the list before you try again.'**
  String get adminContentNotDone;

  /// No description provided for @adminContentFailed.
  ///
  /// In en, this message translates to:
  /// **'The content could not be loaded.'**
  String get adminContentFailed;

  /// No description provided for @adminArticles.
  ///
  /// In en, this message translates to:
  /// **'Article summaries'**
  String get adminArticles;

  /// No description provided for @adminArticlesNote.
  ///
  /// In en, this message translates to:
  /// **'Record a review only after a lawyer has read both summaries of that article. The app then shows the name and the date. When a summary changes, the review no longer counts.'**
  String get adminArticlesNote;

  /// No description provided for @adminNotReviewed.
  ///
  /// In en, this message translates to:
  /// **'Not reviewed'**
  String get adminNotReviewed;

  /// No description provided for @adminReviewed.
  ///
  /// In en, this message translates to:
  /// **'Reviewed'**
  String get adminReviewed;

  /// No description provided for @adminReviewOld.
  ///
  /// In en, this message translates to:
  /// **'The text changed after this review.'**
  String get adminReviewOld;

  /// No description provided for @adminReviewerName.
  ///
  /// In en, this message translates to:
  /// **'Name of the reviewer'**
  String get adminReviewerName;

  /// No description provided for @adminReviewedOn.
  ///
  /// In en, this message translates to:
  /// **'Reviewed on'**
  String get adminReviewedOn;

  /// No description provided for @adminReviewConfirmNeeded.
  ///
  /// In en, this message translates to:
  /// **'Confirm this first.'**
  String get adminReviewConfirmNeeded;

  /// No description provided for @adminReviewRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the review'**
  String get adminReviewRemove;

  /// No description provided for @adminReviewSure.
  ///
  /// In en, this message translates to:
  /// **'This person is a lawyer and has read both summaries.'**
  String get adminReviewSure;

  /// No description provided for @adminApplicationGone.
  ///
  /// In en, this message translates to:
  /// **'This application is no longer waiting for a decision.'**
  String get adminApplicationGone;

  /// No description provided for @adminWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a decision'**
  String get adminWaiting;

  /// No description provided for @adminNowApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved. The profile is published.'**
  String get adminNowApproved;

  /// No description provided for @adminNowRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected. The advocate reads your reason.'**
  String get adminNowRejected;

  /// No description provided for @applicationArea.
  ///
  /// In en, this message translates to:
  /// **'Main practice area'**
  String get applicationArea;

  /// No description provided for @applicationChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose one.'**
  String get applicationChoose;

  /// No description provided for @applicationEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get applicationEducation;

  /// No description provided for @applicationEducationNote.
  ///
  /// In en, this message translates to:
  /// **'For example: LLB (Hons), University of Peshawar, 2014'**
  String get applicationEducationNote;

  /// No description provided for @applicationPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo of your bar card (optional)'**
  String get applicationPhoto;

  /// No description provided for @applicationPhotoNote.
  ///
  /// In en, this message translates to:
  /// **'Only you and the administrators of HaqSathi can see it. It is deleted with your account.'**
  String get applicationPhotoNote;

  /// No description provided for @applicationPhotoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get applicationPhotoAdd;

  /// No description provided for @applicationPhotoChange.
  ///
  /// In en, this message translates to:
  /// **'Choose another photo'**
  String get applicationPhotoChange;

  /// No description provided for @applicationPhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Your bar card is added'**
  String get applicationPhotoAdded;

  /// No description provided for @applicationPhotoBefore.
  ///
  /// In en, this message translates to:
  /// **'The photo from your last application stays'**
  String get applicationPhotoBefore;

  /// No description provided for @applicationPhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the photo'**
  String get applicationPhotoRemove;

  /// No description provided for @applicationPhotoUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This photo cannot be opened. Choose another one.'**
  String get applicationPhotoUnreadable;

  /// No description provided for @applicationPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be sent, so nothing was sent. Try again, or remove the photo.'**
  String get applicationPhotoFailed;

  /// No description provided for @applicationCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get applicationCity;

  /// No description provided for @deleteAccountFiles.
  ///
  /// In en, this message translates to:
  /// **'A voice note or the photo of your bar card could not be deleted, so your account was not deleted. Check your connection and try again.'**
  String get deleteAccountFiles;

  /// No description provided for @proBono.
  ///
  /// In en, this message translates to:
  /// **'Pro Bono'**
  String get proBono;

  /// No description provided for @consentBefore.
  ///
  /// In en, this message translates to:
  /// **'Before\nyou enter'**
  String get consentBefore;

  /// No description provided for @adminToReview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No lawyer is waiting} =1{1 lawyer to review} other{{count} lawyers to review}}'**
  String adminToReview(int count);

  /// No description provided for @adminOpenQueue.
  ///
  /// In en, this message translates to:
  /// **'Open the queue'**
  String get adminOpenQueue;

  /// No description provided for @adminRejectLabel.
  ///
  /// In en, this message translates to:
  /// **'If you reject, write the reason'**
  String get adminRejectLabel;

  /// No description provided for @discoverCity.
  ///
  /// In en, this message translates to:
  /// **'City: {city}. Change'**
  String discoverCity(String city);

  /// No description provided for @requestTo.
  ///
  /// In en, this message translates to:
  /// **'To {name}'**
  String requestTo(String name);

  /// No description provided for @historyCases.
  ///
  /// In en, this message translates to:
  /// **'Your cases'**
  String get historyCases;

  /// No description provided for @requestsYours.
  ///
  /// In en, this message translates to:
  /// **'Your requests'**
  String get requestsYours;

  /// No description provided for @casesNoHearing.
  ///
  /// In en, this message translates to:
  /// **'No hearing planned'**
  String get casesNoHearing;

  /// No description provided for @caseUpdateWrite.
  ///
  /// In en, this message translates to:
  /// **'Write an update'**
  String get caseUpdateWrite;

  /// No description provided for @rightsAsk.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get rightsAsk;

  /// No description provided for @rightsQuestion.
  ///
  /// In en, this message translates to:
  /// **'Your question'**
  String get rightsQuestion;

  /// No description provided for @rightsShelfEmpty.
  ///
  /// In en, this message translates to:
  /// **'Type or speak what happened. The right book opens here.'**
  String get rightsShelfEmpty;

  /// No description provided for @rightsBook.
  ///
  /// In en, this message translates to:
  /// **'Article {number}, {title}'**
  String rightsBook(String number, String title);

  /// No description provided for @rightsAlso.
  ///
  /// In en, this message translates to:
  /// **'See also:'**
  String get rightsAlso;

  /// No description provided for @rightsFullArticle.
  ///
  /// In en, this message translates to:
  /// **'Full article'**
  String get rightsFullArticle;

  /// No description provided for @rightsPage.
  ///
  /// In en, this message translates to:
  /// **'{page} of {count}'**
  String rightsPage(int page, int count);

  /// No description provided for @rightsNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get rightsNextPage;

  /// No description provided for @rightsPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get rightsPreviousPage;

  /// No description provided for @offlineTitle.
  ///
  /// In en, this message translates to:
  /// **'You are offline'**
  String get offlineTitle;

  /// No description provided for @authNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'Not set up yet. Use Google.'**
  String get authNotSetUp;

  /// No description provided for @authSmsNotSent.
  ///
  /// In en, this message translates to:
  /// **'The SMS could not be sent. Check the number, or use Google.'**
  String get authSmsNotSent;

  /// No description provided for @authWrongCode.
  ///
  /// In en, this message translates to:
  /// **'This code is wrong or too old. Check it, or send a new one.'**
  String get authWrongCode;

  /// No description provided for @profileSignedInPhone.
  ///
  /// In en, this message translates to:
  /// **'Signed in with your phone number'**
  String get profileSignedInPhone;

  /// No description provided for @signUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Know your rights.\nReach a verified lawyer.'**
  String get signUpTitle;

  /// No description provided for @signUpOther.
  ///
  /// In en, this message translates to:
  /// **'اپنے حقوق جانیں، تصدیق شدہ وکیل تک پہنچیں۔'**
  String get signUpOther;

  /// No description provided for @signUpName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get signUpName;

  /// No description provided for @signUpNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get signUpNameHint;

  /// No description provided for @signUpPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get signUpPhone;

  /// No description provided for @signUpSend.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get signUpSend;

  /// No description provided for @signUpSendAgain.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get signUpSendAgain;

  /// No description provided for @signUpCode.
  ///
  /// In en, this message translates to:
  /// **'Verification code (OTP)'**
  String get signUpCode;

  /// No description provided for @signUpVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified ✓'**
  String get signUpVerified;

  /// No description provided for @signUpContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get signUpContinue;

  /// No description provided for @signUpOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get signUpOr;

  /// No description provided for @signUpGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get signUpGoogle;

  /// No description provided for @signUpFacebook.
  ///
  /// In en, this message translates to:
  /// **'Facebook'**
  String get signUpFacebook;

  /// No description provided for @signUpNameFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter your name first.'**
  String get signUpNameFirst;

  /// No description provided for @signUpPhoneFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number first.'**
  String get signUpPhoneFirst;

  /// No description provided for @signUpPhoneWrong.
  ///
  /// In en, this message translates to:
  /// **'Enter a mobile number, for example 300 1234567.'**
  String get signUpPhoneWrong;

  /// No description provided for @signUpSendFirst.
  ///
  /// In en, this message translates to:
  /// **'Press “Send code” first.'**
  String get signUpSendFirst;

  /// No description provided for @signUpCodeMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6 digits of the code.'**
  String get signUpCodeMissing;

  /// No description provided for @signUpSent.
  ///
  /// In en, this message translates to:
  /// **'The code is on its way by SMS.'**
  String get signUpSent;

  /// No description provided for @signUpChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the code…'**
  String get signUpChecking;

  /// No description provided for @signUpNew.
  ///
  /// In en, this message translates to:
  /// **'New here? [Sign up]'**
  String get signUpNew;

  /// No description provided for @bellAdmin.
  ///
  /// In en, this message translates to:
  /// **'Waiting applications and reports'**
  String get bellAdmin;

  /// No description provided for @discoverAdvocate.
  ///
  /// In en, this message translates to:
  /// **'Advocate, {area}'**
  String discoverAdvocate(String area);

  /// No description provided for @profileSignedInEmail.
  ///
  /// In en, this message translates to:
  /// **'Signed in with your email'**
  String get profileSignedInEmail;

  /// No description provided for @signUpEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signUpEmail;

  /// No description provided for @signUpPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signUpPassword;

  /// No description provided for @signUpPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get signUpPasswordHint;

  /// No description provided for @signUpShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get signUpShowPassword;

  /// No description provided for @signUpHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get signUpHidePassword;

  /// No description provided for @signUpEmailWrong.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address, for example name@example.com.'**
  String get signUpEmailWrong;

  /// No description provided for @signUpPasswordFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get signUpPasswordFirst;

  /// No description provided for @signUpPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters for the password.'**
  String get signUpPasswordShort;

  /// No description provided for @signUpEntering.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signUpEntering;

  /// No description provided for @authEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Sign in instead.'**
  String get authEmailTaken;

  /// No description provided for @authWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password.'**
  String get authWeakPassword;

  /// No description provided for @authEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'This account is not active yet. Please try again later.'**
  String get authEmailNotConfirmed;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @forgotTitle.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get forgotTitle;

  /// No description provided for @forgotWhat.
  ///
  /// In en, this message translates to:
  /// **'We send a code to your email. With it you choose a new password.'**
  String get forgotWhat;

  /// No description provided for @forgotSent.
  ///
  /// In en, this message translates to:
  /// **'If this email has an account, a code is on its way. Look in the spam folder too.'**
  String get forgotSent;

  /// No description provided for @forgotCode.
  ///
  /// In en, this message translates to:
  /// **'Code from the email'**
  String get forgotCode;

  /// No description provided for @forgotCodeMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter all digits of the code from the email.'**
  String get forgotCodeMissing;

  /// No description provided for @forgotCodeWrong.
  ///
  /// In en, this message translates to:
  /// **'This code is wrong. Use the code from the newest email.'**
  String get forgotCodeWrong;

  /// No description provided for @forgotCodeOld.
  ///
  /// In en, this message translates to:
  /// **'This code is too old. Press “Send again” for a new one.'**
  String get forgotCodeOld;

  /// No description provided for @forgotNotSent.
  ///
  /// In en, this message translates to:
  /// **'The email could not be sent. Please try again later.'**
  String get forgotNotSent;

  /// No description provided for @forgotNew.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get forgotNew;

  /// No description provided for @forgotSave.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get forgotSave;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
