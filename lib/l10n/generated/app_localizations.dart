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
  /// **'Your existing account and application status determine your access. The separate lawyer application form is not yet available. Administrator approval is required; nothing is submitted here.'**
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
  /// **'Lawyer application: Rejected; correction and resubmission require the future application form.'**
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
