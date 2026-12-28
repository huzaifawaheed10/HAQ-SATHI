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
  /// **'1–4 years'**
  String get directoryExperienceOneToFour;

  /// No description provided for @directoryExperienceFiveToNine.
  ///
  /// In en, this message translates to:
  /// **'5–9 years'**
  String get directoryExperienceFiveToNine;

  /// No description provided for @directoryExperienceTenToFourteen.
  ///
  /// In en, this message translates to:
  /// **'10–14 years'**
  String get directoryExperienceTenToFourteen;

  /// No description provided for @directoryExperienceFifteenToNineteen.
  ///
  /// In en, this message translates to:
  /// **'15–19 years'**
  String get directoryExperienceFifteenToNineteen;

  /// No description provided for @directoryExperienceTwentyPlus.
  ///
  /// In en, this message translates to:
  /// **'20+ years'**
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

  /// No description provided for @portfolioYearsValue.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, =1{1 year} other{{years} years}}'**
  String portfolioYearsValue(int years);

  /// No description provided for @portfolioConsultationLabel.
  ///
  /// In en, this message translates to:
  /// **'Consultation'**
  String get portfolioConsultationLabel;

  /// No description provided for @portfolioFeeValue.
  ///
  /// In en, this message translates to:
  /// **'Rs. {amount}'**
  String portfolioFeeValue(String amount);

  /// No description provided for @directoryFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter by'**
  String get directoryFilterTitle;

  /// No description provided for @directoryFilterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply filters'**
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
  /// **'Courts and languages'**
  String get portfolioCourtsLanguages;

  /// No description provided for @portfolioEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get portfolioEducation;

  /// No description provided for @portfolioHighlights.
  ///
  /// In en, this message translates to:
  /// **'Case highlights provided by the lawyer'**
  String get portfolioHighlights;

  /// No description provided for @portfolioOffice.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get portfolioOffice;

  /// No description provided for @portfolioDirections.
  ///
  /// In en, this message translates to:
  /// **'Get directions'**
  String get portfolioDirections;

  /// No description provided for @portfolioDirectionsError.
  ///
  /// In en, this message translates to:
  /// **'No map app could open this office pin.'**
  String get portfolioDirectionsError;

  /// No description provided for @portfolioNoPin.
  ///
  /// In en, this message translates to:
  /// **'An office pin has not been shared.'**
  String get portfolioNoPin;

  /// No description provided for @portfolioPhonePrivacy.
  ///
  /// In en, this message translates to:
  /// **'A phone number is available only after acceptance and the number owner\'s explicit sharing permission.'**
  String get portfolioPhonePrivacy;

  /// No description provided for @directoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a lawyer'**
  String get directoryTitle;

  /// No description provided for @directorySearch.
  ///
  /// In en, this message translates to:
  /// **'Search by lawyer name'**
  String get directorySearch;

  /// No description provided for @directoryCity.
  ///
  /// In en, this message translates to:
  /// **'City (optional)'**
  String get directoryCity;

  /// No description provided for @directoryMaximumFee.
  ///
  /// In en, this message translates to:
  /// **'Maximum consultation fee (PKR)'**
  String get directoryMaximumFee;

  /// No description provided for @directoryInvalidFee.
  ///
  /// In en, this message translates to:
  /// **'Enter a non-negative whole amount in PKR.'**
  String get directoryInvalidFee;

  /// No description provided for @directoryApply.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get directoryApply;

  /// No description provided for @directoryReset.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get directoryReset;

  /// No description provided for @directoryIntro.
  ///
  /// In en, this message translates to:
  /// **'No emergency? You can still talk to a lawyer about any legal question.'**
  String get directoryIntro;

  /// No description provided for @directoryLoading.
  ///
  /// In en, this message translates to:
  /// **'Looking for lawyers…'**
  String get directoryLoading;

  /// No description provided for @directoryError.
  ///
  /// In en, this message translates to:
  /// **'Lawyers could not be loaded. Check your connection and try again.'**
  String get directoryError;

  /// No description provided for @directoryCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get directoryCategories;

  /// No description provided for @directoryAll.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get directoryAll;

  /// No description provided for @directoryAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available lawyers'**
  String get directoryAvailable;

  /// No description provided for @directoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No available lawyers match your search. Try another city or clear the filters.'**
  String get directoryEmpty;

  /// No description provided for @directoryPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get directoryPrevious;

  /// No description provided for @directoryNext.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get directoryNext;

  /// No description provided for @directoryUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Name not provided'**
  String get directoryUnnamed;

  /// No description provided for @directoryExperience.
  ///
  /// In en, this message translates to:
  /// **'Experience: {years, plural, =1{1 year} other{{years} years}}'**
  String directoryExperience(int years);

  /// No description provided for @directoryFee.
  ///
  /// In en, this message translates to:
  /// **'Consultation fee: PKR {amount}'**
  String directoryFee(String amount);

  /// No description provided for @directoryProBono.
  ///
  /// In en, this message translates to:
  /// **'Accepts free cases'**
  String get directoryProBono;

  /// No description provided for @directoryLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get directoryLanguages;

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

  /// No description provided for @adminReviewCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get adminReviewCity;

  /// No description provided for @adminReviewApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve and publish profile'**
  String get adminReviewApprove;

  /// No description provided for @adminReviewReject.
  ///
  /// In en, this message translates to:
  /// **'Reject with reason'**
  String get adminReviewReject;

  /// No description provided for @adminReviewReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for rejection'**
  String get adminReviewReason;

  /// No description provided for @adminReviewConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm that you have independently verified the submitted license. Approval publishes the profile.'**
  String get adminReviewConfirm;

  /// No description provided for @adminApplicationsPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 application pending} other{{count} applications pending}}'**
  String adminApplicationsPending(int count);

  /// No description provided for @lawyerApplicationTitle.
  ///
  /// In en, this message translates to:
  /// **'Lawyer application'**
  String get lawyerApplicationTitle;

  /// No description provided for @applicationIntro.
  ///
  /// In en, this message translates to:
  /// **'Submit your full name, license number and bar council for administrator review. You remain a Citizen until approved.'**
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
  /// **'Submitted license number'**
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

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile & Settings'**
  String get profileTitle;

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

  /// No description provided for @profileFamilyAlert.
  ///
  /// In en, this message translates to:
  /// **'Family Alert'**
  String get profileFamilyAlert;

  /// No description provided for @profilePhoneHelper.
  ///
  /// In en, this message translates to:
  /// **'A lawyer can see it only after accepting your request, and only if you share it.'**
  String get profilePhoneHelper;

  /// No description provided for @profileStorageNote.
  ///
  /// In en, this message translates to:
  /// **'Stored: your profile, requests and reports. Not stored: your questions and your location.'**
  String get profileStorageNote;

  /// No description provided for @profileArticleCountNote.
  ///
  /// In en, this message translates to:
  /// **'We count how often an article is opened, without your name or your question.'**
  String get profileArticleCountNote;

  /// No description provided for @profileGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google account'**
  String get profileGoogle;

  /// No description provided for @profileFacebook.
  ///
  /// In en, this message translates to:
  /// **'Facebook account'**
  String get profileFacebook;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profilePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get profilePhone;

  /// No description provided for @profileCity.
  ///
  /// In en, this message translates to:
  /// **'My city'**
  String get profileCity;

  /// No description provided for @profileEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency contact number'**
  String get profileEmergency;

  /// No description provided for @profilePrivacy.
  ///
  /// In en, this message translates to:
  /// **'A lawyer can see your current phone number, including changes, only after accepting your request and with your permission. Your emergency contact number stays private.'**
  String get profilePrivacy;

  /// No description provided for @profileOptional.
  ///
  /// In en, this message translates to:
  /// **'All fields are optional. Clear a field to remove its value.'**
  String get profileOptional;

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

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create account'**
  String get getStarted;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to HaqSathi'**
  String get signInTitle;

  /// No description provided for @signInDescription.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google. A new account is a citizen account until a lawyer application is approved.'**
  String get signInDescription;

  /// No description provided for @chooseRegistration.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to join'**
  String get chooseRegistration;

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

  /// No description provided for @citizenChoiceHelp.
  ///
  /// In en, this message translates to:
  /// **'Find legal information and connect with lawyers.'**
  String get citizenChoiceHelp;

  /// No description provided for @lawyerChoiceHelp.
  ///
  /// In en, this message translates to:
  /// **'Apply to be listed as a lawyer.'**
  String get lawyerChoiceHelp;

  /// No description provided for @serverCitizen.
  ///
  /// In en, this message translates to:
  /// **'Current account: Citizen'**
  String get serverCitizen;

  /// No description provided for @signInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInGoogle;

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

  /// No description provided for @consentAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept and continue'**
  String get consentAccept;

  /// No description provided for @consentDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get consentDecline;

  /// No description provided for @consentDeclined.
  ///
  /// In en, this message translates to:
  /// **'To use your account, please accept the privacy text. You can read it again at any time.'**
  String get consentDeclined;

  /// No description provided for @consentReview.
  ///
  /// In en, this message translates to:
  /// **'Read the privacy text'**
  String get consentReview;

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

  /// No description provided for @alreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'Already registered? Sign in'**
  String get alreadyRegistered;

  /// No description provided for @newHere.
  ///
  /// In en, this message translates to:
  /// **'New here? Create account'**
  String get newHere;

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
  /// **'This deletes your account, your profile, your phone numbers, your requests and notices, and your record of accepting the privacy text. A lawyer keeps their own record of a case, without a link to your account. Lawyers who accepted your requests are told that your account is not active. Reports you made stay for 2 years without your name. If your account is suspended or someone has blocked you, a code made from your Google sign-in stays for 2 years, with the reason for the suspension. It is used only to recognise you if you sign up again.'**
  String get deleteAccountCitizen;

  /// No description provided for @deleteAccountLawyer.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account, your public profile, your licence details, and your private cases, notes and fees. Clients keep the updates you shared with them. People whose requests you accepted are told that you are not available. Reports and admin actions stay for 2 years without your name. If you are suspended, your licence number and the reason stay for 2 years too. If someone has blocked you, a code made from your Google sign-in stays for 2 years. It is used only to recognise you if you sign up again.'**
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

  /// No description provided for @policyDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft for legal review. It is not final.'**
  String get policyDraft;

  /// No description provided for @emergencyFamilyMessage.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi alert: police have stopped or arrested me. Please check on me and help me reach a lawyer.'**
  String get emergencyFamilyMessage;

  /// No description provided for @accountAge.
  ///
  /// In en, this message translates to:
  /// **'An account is for people aged 18 or older. Anyone may read Ask Rights and the Emergency Guide.'**
  String get accountAge;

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

  /// No description provided for @termsAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept the terms of use'**
  String get termsAccept;

  /// No description provided for @consentAlsoTerms.
  ///
  /// In en, this message translates to:
  /// **'Pressing Accept and continue also accepts the terms of use below.'**
  String get consentAlsoTerms;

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
  /// **'Confirm reinstatement'**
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

  /// No description provided for @whyTitle.
  ///
  /// In en, this message translates to:
  /// **'Why HaqSathi'**
  String get whyTitle;

  /// No description provided for @whyRights.
  ///
  /// In en, this message translates to:
  /// **'Know your constitutional rights in simple Urdu and English'**
  String get whyRights;

  /// No description provided for @whyEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency guide and family alert in one tap'**
  String get whyEmergency;

  /// No description provided for @whyLawyers.
  ///
  /// In en, this message translates to:
  /// **'Verified lawyers near you, with free-case options'**
  String get whyLawyers;

  /// No description provided for @phoneAfterAccept.
  ///
  /// In en, this message translates to:
  /// **'Your phone number is shared with a lawyer only after they accept your request.'**
  String get phoneAfterAccept;

  /// No description provided for @alreadySignIn.
  ///
  /// In en, this message translates to:
  /// **'Already registered? [Sign in]'**
  String get alreadySignIn;

  /// No description provided for @agreeByContinuing.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the [terms] and [privacy policy].'**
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
  /// **'Describe what happened'**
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
  /// **'Emergency: police stopped or arrested someone'**
  String get rightsEmergency;

  /// No description provided for @rightsEmergencyOpens.
  ///
  /// In en, this message translates to:
  /// **'Open rights, family alert & helplines →'**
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
  /// **'Try a shorter word, such as \"arrest\" or \"police\", or pick an article below.'**
  String get rightsNoMatchHelp;

  /// No description provided for @rightsArticleTitle.
  ///
  /// In en, this message translates to:
  /// **'Article {number} · {title}'**
  String rightsArticleTitle(String number, String title);

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Rights and the Emergency guide still work. Lawyer search needs internet.'**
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
  /// **'Works offline · reviewed summary'**
  String get offlineReviewed;

  /// No description provided for @offlineNotReviewed.
  ///
  /// In en, this message translates to:
  /// **'Works offline · not reviewed yet'**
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
  /// **'Emergency Contact: {phone}'**
  String guideContact(String phone);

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
