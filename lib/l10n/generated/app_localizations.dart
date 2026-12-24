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

  /// No description provided for @deleteQuestionHistory.
  ///
  /// In en, this message translates to:
  /// **'Delete question history'**
  String get deleteQuestionHistory;

  /// No description provided for @deleteQuestionHistoryConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete your saved questions? Consultation requests and shared cases will not be deleted. This cannot be undone.'**
  String get deleteQuestionHistoryConfirmation;

  /// No description provided for @questionHistoryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Saved questions were deleted. Questions added during deletion may remain.'**
  String get questionHistoryDeleted;

  /// No description provided for @questionHistoryUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Deletion could not be confirmed. Your history may already be empty, or access may have changed. Please check your account and try again.'**
  String get questionHistoryUnconfirmed;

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

  /// No description provided for @localCityTitle.
  ///
  /// In en, this message translates to:
  /// **'City location preview'**
  String get localCityTitle;

  /// No description provided for @localCityNotice.
  ///
  /// In en, this message translates to:
  /// **'Local preview only. Four source-checked cities are provisional; distance is unavailable and this does not change your search.'**
  String get localCityNotice;

  /// No description provided for @localCityInput.
  ///
  /// In en, this message translates to:
  /// **'Exact city name (English or Urdu)'**
  String get localCityInput;

  /// No description provided for @localCityCheck.
  ///
  /// In en, this message translates to:
  /// **'Check city locally'**
  String get localCityCheck;

  /// No description provided for @localCityLoading.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get localCityLoading;

  /// No description provided for @localCityUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No provisional city match is available. Distance remains unavailable.'**
  String get localCityUnavailable;

  /// No description provided for @localCityError.
  ///
  /// In en, this message translates to:
  /// **'The local city reference could not be opened. Try again; distance remains unavailable.'**
  String get localCityError;

  /// No description provided for @localCityAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'This name matches more than one place. Select the provisional city explicitly.'**
  String get localCityAmbiguous;

  /// No description provided for @localCitySelected.
  ///
  /// In en, this message translates to:
  /// **'Provisional city selected for this preview. Distance is unavailable.'**
  String get localCitySelected;

  /// No description provided for @localCityAttribution.
  ///
  /// In en, this message translates to:
  /// **'City data: GeoNames (geonames.org), CC BY 4.0 (creativecommons.org/licenses/by/4.0/). Modified: selected Pakistani places and aliases; approximate and not independently verified.'**
  String get localCityAttribution;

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
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to HaqSathi'**
  String get signInTitle;

  /// No description provided for @signInDescription.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google or Facebook. If you do not have an account, a Citizen account may be created. Your account access is checked after sign-in.'**
  String get signInDescription;

  /// No description provided for @registrationMode.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registrationMode;

  /// No description provided for @signInMode.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInMode;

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
  /// **'Express interest in applying as a lawyer.'**
  String get lawyerChoiceHelp;

  /// No description provided for @abandonedProvider.
  ///
  /// In en, this message translates to:
  /// **'Your choice has been cleared. The browser may still be open. Close it before starting another sign-in. A late return may require you to choose again.'**
  String get abandonedProvider;

  /// No description provided for @browserClosed.
  ///
  /// In en, this message translates to:
  /// **'I have closed the browser'**
  String get browserClosed;

  /// No description provided for @chooseAgain.
  ///
  /// In en, this message translates to:
  /// **'The return could not be matched safely to your latest choice. Please choose again for this account.'**
  String get chooseAgain;

  /// No description provided for @chooseRegistrationAgain.
  ///
  /// In en, this message translates to:
  /// **'Choose registration interest'**
  String get chooseRegistrationAgain;

  /// No description provided for @confirmRegistration.
  ///
  /// In en, this message translates to:
  /// **'Confirm your choice'**
  String get confirmRegistration;

  /// No description provided for @confirmCitizen.
  ///
  /// In en, this message translates to:
  /// **'You chose to join as a citizen.'**
  String get confirmCitizen;

  /// No description provided for @confirmLawyer.
  ///
  /// In en, this message translates to:
  /// **'You chose to apply as a lawyer.'**
  String get confirmLawyer;

  /// No description provided for @registrationAuthority.
  ///
  /// In en, this message translates to:
  /// **'Your existing account and application status determine your access. Administrator approval is required; nothing is submitted here. Open the separate lawyer application to apply.'**
  String get registrationAuthority;

  /// No description provided for @serverCitizen.
  ///
  /// In en, this message translates to:
  /// **'Current account: Citizen'**
  String get serverCitizen;

  /// No description provided for @serverLawyer.
  ///
  /// In en, this message translates to:
  /// **'Current account: Lawyer'**
  String get serverLawyer;

  /// No description provided for @serverAdmin.
  ///
  /// In en, this message translates to:
  /// **'Current account: Administrator'**
  String get serverAdmin;

  /// No description provided for @applicationPending.
  ///
  /// In en, this message translates to:
  /// **'Lawyer application: Pending review'**
  String get applicationPending;

  /// No description provided for @applicationRejected.
  ///
  /// In en, this message translates to:
  /// **'Lawyer application: Rejected; open your application to correct and resubmit.'**
  String get applicationRejected;

  /// No description provided for @confirmChoice.
  ///
  /// In en, this message translates to:
  /// **'Confirm and continue'**
  String get confirmChoice;

  /// No description provided for @discardChoice.
  ///
  /// In en, this message translates to:
  /// **'Discard choice'**
  String get discardChoice;

  /// No description provided for @signInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInGoogle;

  /// No description provided for @signInFacebook.
  ///
  /// In en, this message translates to:
  /// **'Continue with Facebook'**
  String get signInFacebook;

  /// No description provided for @openingProvider.
  ///
  /// In en, this message translates to:
  /// **'Opening sign-in…'**
  String get openingProvider;

  /// No description provided for @waitingProvider.
  ///
  /// In en, this message translates to:
  /// **'Complete sign-in in your browser, then return to HaqSathi. If you cancelled, return here to try again.'**
  String get waitingProvider;

  /// No description provided for @returnToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Return to sign in'**
  String get returnToSignIn;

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
  /// **'This account cannot access its workspace right now.'**
  String get accountRestricted;

  /// No description provided for @accountInactive.
  ///
  /// In en, this message translates to:
  /// **'This account is inactive. Sign out or try again later.'**
  String get accountInactive;

  /// No description provided for @lawyerSuspended.
  ///
  /// In en, this message translates to:
  /// **'This lawyer account is suspended. Reinstatement requires administrator review.'**
  String get lawyerSuspended;

  /// No description provided for @accountReady.
  ///
  /// In en, this message translates to:
  /// **'You are signed in. Your workspace is not available yet.'**
  String get accountReady;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Safety'**
  String get consentTitle;

  /// No description provided for @consentEnglishNotice.
  ///
  /// In en, this message translates to:
  /// **'This development consent is available in English only. An Urdu version is awaiting review.'**
  String get consentEnglishNotice;

  /// No description provided for @consentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The required consent version is not available for review in this app. Please try again later.'**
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
  /// **'Consent-gated features are unavailable until you accept the current consent.'**
  String get consentDeclined;

  /// No description provided for @consentReview.
  ///
  /// In en, this message translates to:
  /// **'Review consent'**
  String get consentReview;

  /// No description provided for @consentFailure.
  ///
  /// In en, this message translates to:
  /// **'We could not record your consent. Please try again.'**
  String get consentFailure;

  /// No description provided for @consentSaving.
  ///
  /// In en, this message translates to:
  /// **'Recording your choice…'**
  String get consentSaving;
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
