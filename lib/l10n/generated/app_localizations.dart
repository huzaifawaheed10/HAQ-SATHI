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
  /// **'The app was built without its connection settings. Please install the latest version.'**
  String get bootstrapMissingConfig;

  /// No description provided for @bootstrapWrongProject.
  ///
  /// In en, this message translates to:
  /// **'This copy of the app is not set up correctly. Please install the latest version.'**
  String get bootstrapWrongProject;

  /// No description provided for @bootstrapWrongKey.
  ///
  /// In en, this message translates to:
  /// **'This copy of the app has a wrong connection key. Please install the latest version.'**
  String get bootstrapWrongKey;

  /// No description provided for @bootstrapInitFailed.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi could not start. Close the app and open it again.'**
  String get bootstrapInitFailed;

  /// No description provided for @tabRights.
  ///
  /// In en, this message translates to:
  /// **'Rights'**
  String get tabRights;

  /// No description provided for @tabEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get tabEmergency;

  /// No description provided for @tabLawyers.
  ///
  /// In en, this message translates to:
  /// **'Lawyers'**
  String get tabLawyers;

  /// No description provided for @tabRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get tabRequests;

  /// No description provided for @tabCases.
  ///
  /// In en, this message translates to:
  /// **'Cases'**
  String get tabCases;

  /// No description provided for @tabContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get tabContent;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your history'**
  String get historyTitle;

  /// No description provided for @earnings.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get earnings;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'This is required'**
  String get required;

  /// No description provided for @any.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get any;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @notAdvice.
  ///
  /// In en, this message translates to:
  /// **'General legal information, not legal advice. For your own case, speak to a lawyer.'**
  String get notAdvice;

  /// No description provided for @errorTitle.
  ///
  /// In en, this message translates to:
  /// **'That did not work'**
  String get errorTitle;

  /// No description provided for @errorOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection to HaqSathi. Check your internet and try again.'**
  String get errorOffline;

  /// No description provided for @errorPermission.
  ///
  /// In en, this message translates to:
  /// **'Your account is not allowed to do this.'**
  String get errorPermission;

  /// No description provided for @errorInvalid.
  ///
  /// In en, this message translates to:
  /// **'Something you entered was not accepted. Check it and try again.'**
  String get errorInvalid;

  /// No description provided for @errorConflict.
  ///
  /// In en, this message translates to:
  /// **'This has changed since you opened it. Refresh and try again.'**
  String get errorConflict;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a little and try again.'**
  String get errorRateLimited;

  /// No description provided for @errorCredentials.
  ///
  /// In en, this message translates to:
  /// **'The email or password is wrong.'**
  String get errorCredentials;

  /// No description provided for @errorEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'This account is not active yet. Please try again later.'**
  String get errorEmailNotConfirmed;

  /// No description provided for @errorEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Sign in instead.'**
  String get errorEmailTaken;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password.'**
  String get errorWeakPassword;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnknown;

  /// No description provided for @noAppFound.
  ///
  /// In en, this message translates to:
  /// **'No app on this phone can open this.'**
  String get noAppFound;

  /// No description provided for @offlineNote.
  ///
  /// In en, this message translates to:
  /// **'You are offline. Showing the information saved on this phone.'**
  String get offlineNote;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @newHere.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get newHere;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get haveAccount;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @passwordRule.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get passwordRule;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @enterEmailFirst.
  ///
  /// In en, this message translates to:
  /// **'Enter your email first.'**
  String get enterEmailFirst;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email.'**
  String get invalidEmail;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'If this email has an account, a reset link is on its way.'**
  String get resetSent;

  /// No description provided for @continueGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueGoogle;

  /// No description provided for @continueFacebook.
  ///
  /// In en, this message translates to:
  /// **'Continue with Facebook'**
  String get continueFacebook;

  /// No description provided for @continueGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue without an account'**
  String get continueGuest;

  /// No description provided for @roleCitizen.
  ///
  /// In en, this message translates to:
  /// **'Citizen'**
  String get roleCitizen;

  /// No description provided for @roleLawyer.
  ///
  /// In en, this message translates to:
  /// **'Lawyer'**
  String get roleLawyer;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @lawyerSignUpNote.
  ///
  /// In en, this message translates to:
  /// **'After you sign in, send your license details. You appear to citizens only after an admin checks them.'**
  String get lawyerSignUpNote;

  /// No description provided for @phonePromise.
  ///
  /// In en, this message translates to:
  /// **'Your phone number stays hidden until you choose to share it.'**
  String get phonePromise;

  /// No description provided for @signInNeeded.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use this'**
  String get signInNeeded;

  /// No description provided for @signInNeededBody.
  ///
  /// In en, this message translates to:
  /// **'Requests, reports and saved history need a citizen account.'**
  String get signInNeededBody;

  /// No description provided for @signedInWith.
  ///
  /// In en, this message translates to:
  /// **'Signed in with {name}'**
  String signedInWith(String name);

  /// No description provided for @deactivatedTitle.
  ///
  /// In en, this message translates to:
  /// **'This account is switched off'**
  String get deactivatedTitle;

  /// No description provided for @deactivatedBody.
  ///
  /// In en, this message translates to:
  /// **'You can still read public information after signing out, or delete the account.'**
  String get deactivatedBody;

  /// No description provided for @openRights.
  ///
  /// In en, this message translates to:
  /// **'Open rights information'**
  String get openRights;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Safety'**
  String get consentTitle;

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

  /// No description provided for @updateForConsent.
  ///
  /// In en, this message translates to:
  /// **'Please update the app to read and accept the latest privacy terms.'**
  String get updateForConsent;

  /// No description provided for @readPolicy.
  ///
  /// In en, this message translates to:
  /// **'Read the privacy policy'**
  String get readPolicy;

  /// No description provided for @consent1Title.
  ///
  /// In en, this message translates to:
  /// **'Information, not advice'**
  String get consent1Title;

  /// No description provided for @consent1.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi provides general legal information, not legal advice. It does not replace advice from a lawyer.'**
  String get consent1;

  /// No description provided for @consent2Title.
  ///
  /// In en, this message translates to:
  /// **'What “Verified” means'**
  String get consent2Title;

  /// No description provided for @consent2.
  ///
  /// In en, this message translates to:
  /// **'We review the bar and licence credentials submitted by lawyers before displaying “Verified”. This review does not guarantee a lawyer’s advice, conduct, availability or case outcome.'**
  String get consent2;

  /// No description provided for @consent3Title.
  ///
  /// In en, this message translates to:
  /// **'Your location'**
  String get consent3Title;

  /// No description provided for @consent3.
  ///
  /// In en, this message translates to:
  /// **'We do not store or upload citizens’ GPS coordinates. If you choose nearby discovery, your device uses your location for that action. No location is sent automatically. A lawyer’s office pin is displayed only if that lawyer separately chooses to share it.'**
  String get consent3;

  /// No description provided for @consent4Title.
  ///
  /// In en, this message translates to:
  /// **'Your name and phone number'**
  String get consent4Title;

  /// No description provided for @consent4.
  ///
  /// In en, this message translates to:
  /// **'When you send a request, the lawyer sees your name and what you wrote. Your phone number is available in HaqSathi only after a consultation is accepted and you separately choose to share it. You may withdraw that permission to block future in-app access. The other person may already have seen or copied your number.'**
  String get consent4;

  /// No description provided for @consent5Title.
  ///
  /// In en, this message translates to:
  /// **'Shared cases'**
  String get consent5Title;

  /// No description provided for @consent5.
  ///
  /// In en, this message translates to:
  /// **'A lawyer may share a case only with its selected client and through a separate choice. The client sees only the shared case details and updates. Private notes, fees, reminders and internal client details remain private. The lawyer may stop future sharing; the client keeps history already shared and may have saved or copied it.'**
  String get consent5;

  /// No description provided for @consent6Title.
  ///
  /// In en, this message translates to:
  /// **'Record of your choice'**
  String get consent6Title;

  /// No description provided for @consent6.
  ///
  /// In en, this message translates to:
  /// **'We record the consent version and time. When the required consent changes, you must accept the new version before using features that require consent. You may decline; consent-gated account, request, contact and case-sharing features will be unavailable.'**
  String get consent6;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'This is permanent. A deleted account cannot be brought back.'**
  String get deleteForever;

  /// No description provided for @deleteRemovedTitle.
  ///
  /// In en, this message translates to:
  /// **'What is erased'**
  String get deleteRemovedTitle;

  /// No description provided for @deleteRemoved1.
  ///
  /// In en, this message translates to:
  /// **'Your login, name, city and phone numbers'**
  String get deleteRemoved1;

  /// No description provided for @deleteRemoved2.
  ///
  /// In en, this message translates to:
  /// **'Your saved questions and notifications'**
  String get deleteRemoved2;

  /// No description provided for @deleteRemoved3.
  ///
  /// In en, this message translates to:
  /// **'Your requests and the text in them'**
  String get deleteRemoved3;

  /// No description provided for @deleteRemovedLawyer.
  ///
  /// In en, this message translates to:
  /// **'Your lawyer profile and all your cases, including cases shared with clients'**
  String get deleteRemovedLawyer;

  /// No description provided for @deleteKeptTitle.
  ///
  /// In en, this message translates to:
  /// **'What is kept'**
  String get deleteKeptTitle;

  /// No description provided for @deleteKept1.
  ///
  /// In en, this message translates to:
  /// **'A lawyer’s own case record, without the link to your account. It may still hold what the lawyer wrote.'**
  String get deleteKept1;

  /// No description provided for @deleteKept2.
  ///
  /// In en, this message translates to:
  /// **'Admin action records without your name, and a report you made while it is still open'**
  String get deleteKept2;

  /// No description provided for @deleteKeptLawyer.
  ///
  /// In en, this message translates to:
  /// **'If you were suspended or had reports against you: your license number, bar council, and the number of reports'**
  String get deleteKeptLawyer;

  /// No description provided for @deleteUnderstand.
  ///
  /// In en, this message translates to:
  /// **'I understand that this cannot be undone.'**
  String get deleteUnderstand;

  /// No description provided for @deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete your account and everything listed above now?'**
  String get deleteConfirm;

  /// No description provided for @deleteDone.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted.'**
  String get deleteDone;

  /// No description provided for @deleteAdminNote.
  ///
  /// In en, this message translates to:
  /// **'Admin accounts cannot be deleted here. The team must remove admin access first.'**
  String get deleteAdminNote;

  /// No description provided for @emergencyBanner.
  ///
  /// In en, this message translates to:
  /// **'Arrested or detained?'**
  String get emergencyBanner;

  /// No description provided for @emergencyBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Open the emergency guide'**
  String get emergencyBannerBody;

  /// No description provided for @describeSituation.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get describeSituation;

  /// No description provided for @describeHint.
  ///
  /// In en, this message translates to:
  /// **'Write in English or Urdu. Do not add names or ID numbers.'**
  String get describeHint;

  /// No description provided for @describeFirst.
  ///
  /// In en, this message translates to:
  /// **'Write a few words about it first.'**
  String get describeFirst;

  /// No description provided for @speak.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get speak;

  /// No description provided for @speechUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice input is not available. Please type instead.'**
  String get speechUnavailable;

  /// No description provided for @findMyRights.
  ///
  /// In en, this message translates to:
  /// **'Find my rights'**
  String get findMyRights;

  /// No description provided for @questionNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The answer is shown, but the question was not saved to your history.'**
  String get questionNotSaved;

  /// No description provided for @noMatch.
  ///
  /// In en, this message translates to:
  /// **'No matching article found'**
  String get noMatch;

  /// No description provided for @noMatchBody.
  ///
  /// In en, this message translates to:
  /// **'This does not mean you have no rights. Try other words, or ask a lawyer.'**
  String get noMatchBody;

  /// No description provided for @resultsFor.
  ///
  /// In en, this message translates to:
  /// **'Results for “{question}”'**
  String resultsFor(String question);

  /// No description provided for @findLawyer.
  ///
  /// In en, this message translates to:
  /// **'Find a lawyer'**
  String get findLawyer;

  /// No description provided for @browseByArticle.
  ///
  /// In en, this message translates to:
  /// **'Browse by article'**
  String get browseByArticle;

  /// No description provided for @noArticlesYet.
  ///
  /// In en, this message translates to:
  /// **'Articles appear here after a lawyer has reviewed them.'**
  String get noArticlesYet;

  /// No description provided for @articleShort.
  ///
  /// In en, this message translates to:
  /// **'Art. {number}'**
  String articleShort(String number);

  /// No description provided for @articleTitle.
  ///
  /// In en, this message translates to:
  /// **'Article {number}'**
  String articleTitle(String number);

  /// No description provided for @articleMissing.
  ///
  /// In en, this message translates to:
  /// **'This article is not available'**
  String get articleMissing;

  /// No description provided for @basedOnArticle.
  ///
  /// In en, this message translates to:
  /// **'Article {number}, Constitution of Pakistan'**
  String basedOnArticle(String number);

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @noVoice.
  ///
  /// In en, this message translates to:
  /// **'This phone has no voice for this language.'**
  String get noVoice;

  /// No description provided for @exactText.
  ///
  /// In en, this message translates to:
  /// **'Exact official text'**
  String get exactText;

  /// No description provided for @reviewedBy.
  ///
  /// In en, this message translates to:
  /// **'Reviewed by {name}'**
  String reviewedBy(String name);

  /// No description provided for @sourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source: Constitution of Pakistan, {edition}'**
  String sourceLabel(String edition);

  /// No description provided for @sourceLabelPage.
  ///
  /// In en, this message translates to:
  /// **'Source: Constitution of Pakistan, {edition}, page {page}'**
  String sourceLabelPage(String edition, String page);

  /// No description provided for @arrestGuide.
  ///
  /// In en, this message translates to:
  /// **'Arrest guide'**
  String get arrestGuide;

  /// No description provided for @guidePending.
  ///
  /// In en, this message translates to:
  /// **'The step-by-step guide will appear here after a lawyer has reviewed it.'**
  String get guidePending;

  /// No description provided for @familyAlert.
  ///
  /// In en, this message translates to:
  /// **'Alert your family'**
  String get familyAlert;

  /// No description provided for @emergencyContact.
  ///
  /// In en, this message translates to:
  /// **'Emergency contact'**
  String get emergencyContact;

  /// No description provided for @addLocation.
  ///
  /// In en, this message translates to:
  /// **'Add my location'**
  String get addLocation;

  /// No description provided for @addLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Used once for this message. Not stored.'**
  String get addLocationBody;

  /// No description provided for @openFilledSms.
  ///
  /// In en, this message translates to:
  /// **'Write the SMS for me'**
  String get openFilledSms;

  /// No description provided for @familyAlertMessage.
  ///
  /// In en, this message translates to:
  /// **'I need help. I may have been arrested or detained. Please contact me and a lawyer.'**
  String get familyAlertMessage;

  /// No description provided for @myLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get myLocation;

  /// No description provided for @smsPreviewTo.
  ///
  /// In en, this message translates to:
  /// **'SMS to {phone}'**
  String smsPreviewTo(String phone);

  /// No description provided for @locationNotAdded.
  ///
  /// In en, this message translates to:
  /// **'(Your location could not be added.)'**
  String get locationNotAdded;

  /// No description provided for @smsYouSend.
  ///
  /// In en, this message translates to:
  /// **'Your SMS app opens next. The message goes only when you press Send there.'**
  String get smsYouSend;

  /// No description provided for @openSms.
  ///
  /// In en, this message translates to:
  /// **'Open SMS'**
  String get openSms;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number.'**
  String get invalidPhone;

  /// No description provided for @helplines.
  ///
  /// In en, this message translates to:
  /// **'Helplines'**
  String get helplines;

  /// No description provided for @noHelplines.
  ///
  /// In en, this message translates to:
  /// **'No checked helpline is available yet.'**
  String get noHelplines;

  /// No description provided for @callNumber.
  ///
  /// In en, this message translates to:
  /// **'Call {phone}'**
  String callNumber(String phone);

  /// No description provided for @keyArticles.
  ///
  /// In en, this message translates to:
  /// **'Your rights if arrested'**
  String get keyArticles;

  /// No description provided for @findLawyerTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a lawyer'**
  String get findLawyerTitle;

  /// No description provided for @allCities.
  ///
  /// In en, this message translates to:
  /// **'All cities'**
  String get allCities;

  /// No description provided for @chooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose city'**
  String get chooseCity;

  /// No description provided for @searchLawyer.
  ///
  /// In en, this message translates to:
  /// **'Name, court or type of case'**
  String get searchLawyer;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @filterBy.
  ///
  /// In en, this message translates to:
  /// **'Filter by'**
  String get filterBy;

  /// No description provided for @noEmergencyNote.
  ///
  /// In en, this message translates to:
  /// **'Lawyers reply when they can. For danger right now, use the Emergency tab.'**
  String get noEmergencyNote;

  /// No description provided for @topCategories.
  ///
  /// In en, this message translates to:
  /// **'Type of case'**
  String get topCategories;

  /// No description provided for @nearMe.
  ///
  /// In en, this message translates to:
  /// **'Lawyers near me'**
  String get nearMe;

  /// No description provided for @usingLocation.
  ///
  /// In en, this message translates to:
  /// **'Sorted by distance from you'**
  String get usingLocation;

  /// No description provided for @locationOff.
  ///
  /// In en, this message translates to:
  /// **'Location is not available'**
  String get locationOff;

  /// No description provided for @locationOffBody.
  ///
  /// In en, this message translates to:
  /// **'You can still choose your city.'**
  String get locationOffBody;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @findingLawyers.
  ///
  /// In en, this message translates to:
  /// **'Finding lawyers…'**
  String get findingLawyers;

  /// No description provided for @noLawyers.
  ///
  /// In en, this message translates to:
  /// **'No lawyers found'**
  String get noLawyers;

  /// No description provided for @noLawyersBody.
  ///
  /// In en, this message translates to:
  /// **'Try another city or fewer filters.'**
  String get noLawyersBody;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @lawyersFound.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 lawyer} other{{n} lawyers}}'**
  String lawyersFound(int n);

  /// No description provided for @kmAway.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String kmAway(String km);

  /// No description provided for @kmAwayAbout.
  ///
  /// In en, this message translates to:
  /// **'about {km} km'**
  String kmAwayAbout(String km);

  /// No description provided for @noFeeSet.
  ///
  /// In en, this message translates to:
  /// **'Ask about fee'**
  String get noFeeSet;

  /// No description provided for @freeCases.
  ///
  /// In en, this message translates to:
  /// **'Takes free cases'**
  String get freeCases;

  /// No description provided for @yearsExperience.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 year of experience} other{{n} years of experience}}'**
  String yearsExperience(int n);

  /// No description provided for @yearsShort.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 year} other{{n} years}}'**
  String yearsShort(int n);

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get available;

  /// No description provided for @notAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not available now'**
  String get notAvailable;

  /// No description provided for @sendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get sendRequest;

  /// No description provided for @workExperience.
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get workExperience;

  /// No description provided for @expUnder1.
  ///
  /// In en, this message translates to:
  /// **'Under 1 year'**
  String get expUnder1;

  /// No description provided for @expRange.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to} years'**
  String expRange(String from, String to);

  /// No description provided for @exp15.
  ///
  /// In en, this message translates to:
  /// **'15+ years'**
  String get exp15;

  /// No description provided for @distance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get distance;

  /// No description provided for @distanceNeedsPlace.
  ///
  /// In en, this message translates to:
  /// **'Choose a city or use “Lawyers near me” first.'**
  String get distanceNeedsPlace;

  /// No description provided for @km.
  ///
  /// In en, this message translates to:
  /// **'{n} km'**
  String km(String n);

  /// No description provided for @consultationFee.
  ///
  /// In en, this message translates to:
  /// **'Consultation fee'**
  String get consultationFee;

  /// No description provided for @anyFee.
  ///
  /// In en, this message translates to:
  /// **'Any fee'**
  String get anyFee;

  /// No description provided for @upTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {amount}'**
  String upTo(String amount);

  /// No description provided for @rupees.
  ///
  /// In en, this message translates to:
  /// **'Rs {amount}'**
  String rupees(String amount);

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Type of case'**
  String get category;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get languages;

  /// No description provided for @freeOnly.
  ///
  /// In en, this message translates to:
  /// **'Takes free cases only'**
  String get freeOnly;

  /// No description provided for @availableNow.
  ///
  /// In en, this message translates to:
  /// **'Available now'**
  String get availableNow;

  /// No description provided for @applyFilters.
  ///
  /// In en, this message translates to:
  /// **'Show lawyers'**
  String get applyFilters;

  /// No description provided for @lawyerUnlisted.
  ///
  /// In en, this message translates to:
  /// **'This lawyer is no longer listed'**
  String get lawyerUnlisted;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @verifiedAdvocate.
  ///
  /// In en, this message translates to:
  /// **'Verified advocate'**
  String get verifiedAdvocate;

  /// No description provided for @advocateProfile.
  ///
  /// In en, this message translates to:
  /// **'Lawyer profile'**
  String get advocateProfile;

  /// No description provided for @experience.
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get experience;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @practiceAreas.
  ///
  /// In en, this message translates to:
  /// **'Practice areas'**
  String get practiceAreas;

  /// No description provided for @courts.
  ///
  /// In en, this message translates to:
  /// **'Courts'**
  String get courts;

  /// No description provided for @courtsLanguages.
  ///
  /// In en, this message translates to:
  /// **'Courts and languages'**
  String get courtsLanguages;

  /// No description provided for @education.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get education;

  /// No description provided for @caseHighlights.
  ///
  /// In en, this message translates to:
  /// **'Case highlights'**
  String get caseHighlights;

  /// No description provided for @highlightsNote.
  ///
  /// In en, this message translates to:
  /// **'Written by the lawyer. HaqSathi has not checked these.'**
  String get highlightsNote;

  /// No description provided for @office.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get office;

  /// No description provided for @getDirections.
  ///
  /// In en, this message translates to:
  /// **'Get directions'**
  String get getDirections;

  /// No description provided for @reportLawyer.
  ///
  /// In en, this message translates to:
  /// **'Report this lawyer'**
  String get reportLawyer;

  /// No description provided for @reason1.
  ///
  /// In en, this message translates to:
  /// **'Asked for money outside the agreed fee'**
  String get reason1;

  /// No description provided for @reason2.
  ///
  /// In en, this message translates to:
  /// **'Rude or unprofessional'**
  String get reason2;

  /// No description provided for @reason3.
  ///
  /// In en, this message translates to:
  /// **'Fake or wrong information'**
  String get reason3;

  /// No description provided for @reason4.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reason4;

  /// No description provided for @detailsOptional.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get detailsOptional;

  /// No description provided for @whatHappened.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get whatHappened;

  /// No description provided for @reportNote.
  ///
  /// In en, this message translates to:
  /// **'Only admins read reports. The lawyer is not told who reported.'**
  String get reportNote;

  /// No description provided for @reportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Send this report about {name}?'**
  String reportConfirm(String name);

  /// No description provided for @sendToAdmin.
  ///
  /// In en, this message translates to:
  /// **'Send to admin'**
  String get sendToAdmin;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent'**
  String get reportSent;

  /// No description provided for @purpose.
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get purpose;

  /// No description provided for @purposeEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get purposeEmergency;

  /// No description provided for @purposeLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal problem'**
  String get purposeLegal;

  /// No description provided for @purposeConsult.
  ///
  /// In en, this message translates to:
  /// **'Consultation'**
  String get purposeConsult;

  /// No description provided for @describeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Describe your problem'**
  String get describeQuestion;

  /// No description provided for @matchedRights.
  ///
  /// In en, this message translates to:
  /// **'Rights from your last search'**
  String get matchedRights;

  /// No description provided for @sharePhoneIfAccepted.
  ///
  /// In en, this message translates to:
  /// **'Share my phone if accepted'**
  String get sharePhoneIfAccepted;

  /// No description provided for @addPhoneFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your phone number in your profile first.'**
  String get addPhoneFirst;

  /// No description provided for @addPhone.
  ///
  /// In en, this message translates to:
  /// **'Add phone number'**
  String get addPhone;

  /// No description provided for @requestNote.
  ///
  /// In en, this message translates to:
  /// **'The lawyer sees your name and this text. Your number is shared only if you switch it on and the lawyer accepts.'**
  String get requestNote;

  /// No description provided for @whatNext.
  ///
  /// In en, this message translates to:
  /// **'What happens next'**
  String get whatNext;

  /// No description provided for @requestNext1.
  ///
  /// In en, this message translates to:
  /// **'The lawyer reads your request.'**
  String get requestNext1;

  /// No description provided for @requestNext2.
  ///
  /// In en, this message translates to:
  /// **'They accept or decline. You see it in History.'**
  String get requestNext2;

  /// No description provided for @requestNext3.
  ///
  /// In en, this message translates to:
  /// **'After acceptance, you can contact each other if a number was shared.'**
  String get requestNext3;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get requestSent;

  /// No description provided for @requestSentBody.
  ///
  /// In en, this message translates to:
  /// **'{name} can now read it. Open History to see the answer.'**
  String requestSentBody(String name);

  /// No description provided for @viewHistory.
  ///
  /// In en, this message translates to:
  /// **'Open history'**
  String get viewHistory;

  /// No description provided for @backToLawyers.
  ///
  /// In en, this message translates to:
  /// **'Back to lawyers'**
  String get backToLawyers;

  /// No description provided for @statusSent.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get statusSent;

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

  /// No description provided for @tabNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get tabNew;

  /// No description provided for @noRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests here'**
  String get noRequests;

  /// No description provided for @noRequestsBody.
  ///
  /// In en, this message translates to:
  /// **'A complete profile helps citizens choose you.'**
  String get noRequestsBody;

  /// No description provided for @completeProfile.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile'**
  String get completeProfile;

  /// No description provided for @availableForRequests.
  ///
  /// In en, this message translates to:
  /// **'Available for requests'**
  String get availableForRequests;

  /// No description provided for @takeFreeCases.
  ///
  /// In en, this message translates to:
  /// **'I take free cases'**
  String get takeFreeCases;

  /// No description provided for @acceptRequest.
  ///
  /// In en, this message translates to:
  /// **'Accept request'**
  String get acceptRequest;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @declineConfirm.
  ///
  /// In en, this message translates to:
  /// **'Decline this request? This cannot be changed later.'**
  String get declineConfirm;

  /// No description provided for @shareMyPhoneWith.
  ///
  /// In en, this message translates to:
  /// **'Share my phone with {name}'**
  String shareMyPhoneWith(String name);

  /// No description provided for @unnamedCitizen.
  ///
  /// In en, this message translates to:
  /// **'Citizen'**
  String get unnamedCitizen;

  /// No description provided for @createCase.
  ///
  /// In en, this message translates to:
  /// **'Create a case'**
  String get createCase;

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @whatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsApp;

  /// No description provided for @phoneNotShared.
  ///
  /// In en, this message translates to:
  /// **'No phone number is shared.'**
  String get phoneNotShared;

  /// No description provided for @shareDocument.
  ///
  /// In en, this message translates to:
  /// **'Share a document'**
  String get shareDocument;

  /// No description provided for @shareDocumentBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF or photo, then pick the app and the chat with {name} yourself. HaqSathi does not store the file.'**
  String shareDocumentBody(String name);

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get chooseFile;

  /// No description provided for @stopSharing.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get stopSharing;

  /// No description provided for @stopSharingPhone.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing my phone'**
  String get stopSharingPhone;

  /// No description provided for @stopSharingPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'This blocks future in-app access to your number. It cannot remove a number the other person already saw or copied.'**
  String get stopSharingPhoneBody;

  /// No description provided for @upcomingDates.
  ///
  /// In en, this message translates to:
  /// **'Upcoming dates'**
  String get upcomingDates;

  /// No description provided for @myRequests.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get myRequests;

  /// No description provided for @noRequestsCitizen.
  ///
  /// In en, this message translates to:
  /// **'You have not sent a request yet.'**
  String get noRequestsCitizen;

  /// No description provided for @savedQuestions.
  ///
  /// In en, this message translates to:
  /// **'Saved questions'**
  String get savedQuestions;

  /// No description provided for @noQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions you ask while signed in are saved here.'**
  String get noQuestions;

  /// No description provided for @deleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this question from your history?'**
  String get deleteQuestion;

  /// No description provided for @documentsNote.
  ///
  /// In en, this message translates to:
  /// **'Documents are shared through your own apps and are never stored in HaqSathi.'**
  String get documentsNote;

  /// No description provided for @myCases.
  ///
  /// In en, this message translates to:
  /// **'My cases'**
  String get myCases;

  /// No description provided for @newCase.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newCase;

  /// No description provided for @newCaseTitle.
  ///
  /// In en, this message translates to:
  /// **'New case'**
  String get newCaseTitle;

  /// No description provided for @editCase.
  ///
  /// In en, this message translates to:
  /// **'Edit case'**
  String get editCase;

  /// No description provided for @caseTitle.
  ///
  /// In en, this message translates to:
  /// **'Case'**
  String get caseTitle;

  /// No description provided for @caseMissing.
  ///
  /// In en, this message translates to:
  /// **'This case is not available'**
  String get caseMissing;

  /// No description provided for @noCases.
  ///
  /// In en, this message translates to:
  /// **'No cases yet'**
  String get noCases;

  /// No description provided for @noCasesBody.
  ///
  /// In en, this message translates to:
  /// **'Add a case to track its stage, hearing and fee.'**
  String get noCasesBody;

  /// No description provided for @visibilityNote.
  ///
  /// In en, this message translates to:
  /// **'Clients see a case only if you share it. They never see fees, private notes or reminders.'**
  String get visibilityNote;

  /// No description provided for @clientIs.
  ///
  /// In en, this message translates to:
  /// **'Client: {name}'**
  String clientIs(String name);

  /// No description provided for @client.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get client;

  /// No description provided for @clientName.
  ///
  /// In en, this message translates to:
  /// **'Client name'**
  String get clientName;

  /// No description provided for @lawyer.
  ///
  /// In en, this message translates to:
  /// **'Lawyer'**
  String get lawyer;

  /// No description provided for @court.
  ///
  /// In en, this message translates to:
  /// **'Court'**
  String get court;

  /// No description provided for @courtPlace.
  ///
  /// In en, this message translates to:
  /// **'Court and city'**
  String get courtPlace;

  /// No description provided for @caseType.
  ///
  /// In en, this message translates to:
  /// **'Case type'**
  String get caseType;

  /// No description provided for @caseTitleField.
  ///
  /// In en, this message translates to:
  /// **'Case title'**
  String get caseTitleField;

  /// No description provided for @civil.
  ///
  /// In en, this message translates to:
  /// **'Civil'**
  String get civil;

  /// No description provided for @hearing.
  ///
  /// In en, this message translates to:
  /// **'Next hearing'**
  String get hearing;

  /// No description provided for @hearingDateTime.
  ///
  /// In en, this message translates to:
  /// **'Hearing date and time'**
  String get hearingDateTime;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get chooseDate;

  /// No description provided for @remindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get remindMe;

  /// No description provided for @noReminder.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get noReminder;

  /// No description provided for @remindHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get remindHour;

  /// No description provided for @remind2Hours.
  ///
  /// In en, this message translates to:
  /// **'2 hours before'**
  String get remind2Hours;

  /// No description provided for @remindDay.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get remindDay;

  /// No description provided for @remind2Days.
  ///
  /// In en, this message translates to:
  /// **'2 days before'**
  String get remind2Days;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Court hearing reminder'**
  String get reminderTitle;

  /// No description provided for @savedNoReminder.
  ///
  /// In en, this message translates to:
  /// **'Saved. Allow notifications in phone settings to get the reminder.'**
  String get savedNoReminder;

  /// No description provided for @nextHearing.
  ///
  /// In en, this message translates to:
  /// **'Next hearing: {date}'**
  String nextHearing(String date);

  /// No description provided for @linkClient.
  ///
  /// In en, this message translates to:
  /// **'Accepted client (optional)'**
  String get linkClient;

  /// No description provided for @noLinkedClient.
  ///
  /// In en, this message translates to:
  /// **'No linked client'**
  String get noLinkedClient;

  /// No description provided for @shareCase.
  ///
  /// In en, this message translates to:
  /// **'Share this case with the client'**
  String get shareCase;

  /// No description provided for @shareCaseBody.
  ///
  /// In en, this message translates to:
  /// **'They see the title, court, stage, hearing and shared updates.'**
  String get shareCaseBody;

  /// No description provided for @freeCase.
  ///
  /// In en, this message translates to:
  /// **'Free case (pro bono)'**
  String get freeCase;

  /// No description provided for @feeRupees.
  ///
  /// In en, this message translates to:
  /// **'Fee in rupees'**
  String get feeRupees;

  /// No description provided for @invalidFee.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount in rupees.'**
  String get invalidFee;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get invalidNumber;

  /// No description provided for @privateNotes.
  ///
  /// In en, this message translates to:
  /// **'Private notes'**
  String get privateNotes;

  /// No description provided for @privateNotesOnly.
  ///
  /// In en, this message translates to:
  /// **'Private notes (only you see these)'**
  String get privateNotesOnly;

  /// No description provided for @saveCase.
  ///
  /// In en, this message translates to:
  /// **'Save case'**
  String get saveCase;

  /// No description provided for @stageFiled.
  ///
  /// In en, this message translates to:
  /// **'Filed'**
  String get stageFiled;

  /// No description provided for @stageHearing.
  ///
  /// In en, this message translates to:
  /// **'Hearing'**
  String get stageHearing;

  /// No description provided for @stageEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence'**
  String get stageEvidence;

  /// No description provided for @stageArguments.
  ///
  /// In en, this message translates to:
  /// **'Arguments'**
  String get stageArguments;

  /// No description provided for @stageJudgment.
  ///
  /// In en, this message translates to:
  /// **'Judgment'**
  String get stageJudgment;

  /// No description provided for @stageClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get stageClosed;

  /// No description provided for @stageOf.
  ///
  /// In en, this message translates to:
  /// **'{stage} (step {step} of {total})'**
  String stageOf(String stage, String step, String total);

  /// No description provided for @progressNote.
  ///
  /// In en, this message translates to:
  /// **'The bar shows the stage of the case. It does not predict the result.'**
  String get progressNote;

  /// No description provided for @moveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to {stage}'**
  String moveTo(String stage);

  /// No description provided for @moveStageBody.
  ///
  /// In en, this message translates to:
  /// **'A case moves forward one step at a time and cannot go back.'**
  String get moveStageBody;

  /// No description provided for @closeCaseBody.
  ///
  /// In en, this message translates to:
  /// **'A closed case cannot be reopened or edited.'**
  String get closeCaseBody;

  /// No description provided for @fee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get fee;

  /// No description provided for @feeIs.
  ///
  /// In en, this message translates to:
  /// **'Fee: {amount}'**
  String feeIs(String amount);

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaid;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @markPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid'**
  String get markPaid;

  /// No description provided for @markPaidBody.
  ///
  /// In en, this message translates to:
  /// **'Mark the full fee as received? This cannot be changed later.'**
  String get markPaidBody;

  /// No description provided for @noPaymentsNote.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi only keeps your record. It does not take or send money.'**
  String get noPaymentsNote;

  /// No description provided for @clientSharing.
  ///
  /// In en, this message translates to:
  /// **'Client access'**
  String get clientSharing;

  /// No description provided for @sharedWith.
  ///
  /// In en, this message translates to:
  /// **'Shared with {name}'**
  String sharedWith(String name);

  /// No description provided for @notShared.
  ///
  /// In en, this message translates to:
  /// **'Only you can see this case.'**
  String get notShared;

  /// No description provided for @sharingEnded.
  ///
  /// In en, this message translates to:
  /// **'Sharing has ended.'**
  String get sharingEnded;

  /// No description provided for @sharingEndedBody.
  ///
  /// In en, this message translates to:
  /// **'The lawyer stopped sharing. You keep what was shared before, but get no new updates.'**
  String get sharingEndedBody;

  /// No description provided for @stopSharingCase.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing this case'**
  String get stopSharingCase;

  /// No description provided for @stopSharingCaseBody.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing this case? The client will keep the history and updates already shared and may have saved or copied them. No future case changes or updates will be shared.'**
  String get stopSharingCaseBody;

  /// No description provided for @quickUpdate.
  ///
  /// In en, this message translates to:
  /// **'Quick update'**
  String get quickUpdate;

  /// No description provided for @updateText.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateText;

  /// No description provided for @writeUpdate.
  ///
  /// In en, this message translates to:
  /// **'Write the update first.'**
  String get writeUpdate;

  /// No description provided for @visibleToClient.
  ///
  /// In en, this message translates to:
  /// **'Visible to client'**
  String get visibleToClient;

  /// No description provided for @onlyYou.
  ///
  /// In en, this message translates to:
  /// **'Only you'**
  String get onlyYou;

  /// No description provided for @shareNeeded.
  ///
  /// In en, this message translates to:
  /// **'This case is not shared with a client.'**
  String get shareNeeded;

  /// No description provided for @postUpdate.
  ///
  /// In en, this message translates to:
  /// **'Post update'**
  String get postUpdate;

  /// No description provided for @timeline.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get timeline;

  /// No description provided for @noUpdates.
  ///
  /// In en, this message translates to:
  /// **'No updates yet.'**
  String get noUpdates;

  /// No description provided for @latestUpdate.
  ///
  /// In en, this message translates to:
  /// **'Latest: {text}'**
  String latestUpdate(String text);

  /// No description provided for @sharedOn.
  ///
  /// In en, this message translates to:
  /// **'Shared on'**
  String get sharedOn;

  /// No description provided for @allTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get allTime;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @moneyReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get moneyReceived;

  /// No description provided for @stillToReceive.
  ///
  /// In en, this message translates to:
  /// **'Still to receive'**
  String get stillToReceive;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @averageFee.
  ///
  /// In en, this message translates to:
  /// **'Average fee'**
  String get averageFee;

  /// No description provided for @completedCases.
  ///
  /// In en, this message translates to:
  /// **'Completed cases'**
  String get completedCases;

  /// No description provided for @freeProBono.
  ///
  /// In en, this message translates to:
  /// **'Free cases'**
  String get freeProBono;

  /// No description provided for @moneyByMonth.
  ///
  /// In en, this message translates to:
  /// **'Money by month'**
  String get moneyByMonth;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get due;

  /// No description provided for @chartTop.
  ///
  /// In en, this message translates to:
  /// **'Tallest bar: {amount}'**
  String chartTop(String amount);

  /// No description provided for @monthSummary.
  ///
  /// In en, this message translates to:
  /// **'{month}: received {paid}, due {due}'**
  String monthSummary(String month, String paid, String due);

  /// No description provided for @noMoneyYet.
  ///
  /// In en, this message translates to:
  /// **'No fees recorded in these months.'**
  String get noMoneyYet;

  /// No description provided for @doneAndPending.
  ///
  /// In en, this message translates to:
  /// **'Done and pending'**
  String get doneAndPending;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @casesByType.
  ///
  /// In en, this message translates to:
  /// **'Cases by type'**
  String get casesByType;

  /// No description provided for @casesByCourt.
  ///
  /// In en, this message translates to:
  /// **'Cases by court'**
  String get casesByCourt;

  /// No description provided for @caseCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 case} other{{n} cases}}'**
  String caseCount(int n);

  /// No description provided for @earningsNote.
  ///
  /// In en, this message translates to:
  /// **'These figures come from the fees you entered. Only you can see them.'**
  String get earningsNote;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get myProfile;

  /// No description provided for @profileSettings.
  ///
  /// In en, this message translates to:
  /// **'Profile and settings'**
  String get profileSettings;

  /// No description provided for @phoneShared.
  ///
  /// In en, this message translates to:
  /// **'Phone (shared only when you allow)'**
  String get phoneShared;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get saveProfile;

  /// No description provided for @activitySummary.
  ///
  /// In en, this message translates to:
  /// **'{n} requests · {m} saved questions'**
  String activitySummary(int n, int m);

  /// No description provided for @storedNote.
  ///
  /// In en, this message translates to:
  /// **'We store your profile, requests and saved questions. We never store your GPS location, voice or documents.'**
  String get storedNote;

  /// No description provided for @deleteHistory.
  ///
  /// In en, this message translates to:
  /// **'Delete saved questions'**
  String get deleteHistory;

  /// No description provided for @deleteHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'Delete all your saved questions? This cannot be undone.'**
  String get deleteHistoryBody;

  /// No description provided for @iAmLawyer.
  ///
  /// In en, this message translates to:
  /// **'I am a lawyer'**
  String get iAmLawyer;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @normal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get normal;

  /// No description provided for @large.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get large;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contactSupport;

  /// No description provided for @licences.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get licences;

  /// No description provided for @sharingControls.
  ///
  /// In en, this message translates to:
  /// **'What I share'**
  String get sharingControls;

  /// No description provided for @sharingIntro.
  ///
  /// In en, this message translates to:
  /// **'Everything you share now. You can stop any of it.'**
  String get sharingIntro;

  /// No description provided for @nothingShared.
  ///
  /// In en, this message translates to:
  /// **'You are not sharing anything'**
  String get nothingShared;

  /// No description provided for @sharedPhoneWith.
  ///
  /// In en, this message translates to:
  /// **'Phone shared with {name}'**
  String sharedPhoneWith(String name);

  /// No description provided for @sharedCaseWith.
  ///
  /// In en, this message translates to:
  /// **'Case shared with {name}'**
  String sharedCaseWith(String name);

  /// No description provided for @since.
  ///
  /// In en, this message translates to:
  /// **'Since {date}'**
  String since(String date);

  /// No description provided for @suspendedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account suspended'**
  String get suspendedTitle;

  /// No description provided for @suspendedBody.
  ///
  /// In en, this message translates to:
  /// **'You are hidden from citizens and cannot work on requests or cases. Reason: {reason}'**
  String suspendedBody(String reason);

  /// No description provided for @licenseVerified.
  ///
  /// In en, this message translates to:
  /// **'License verified'**
  String get licenseVerified;

  /// No description provided for @licenseLocked.
  ///
  /// In en, this message translates to:
  /// **'Checked details can only be changed by an admin.'**
  String get licenseLocked;

  /// No description provided for @licenseNumber.
  ///
  /// In en, this message translates to:
  /// **'License number'**
  String get licenseNumber;

  /// No description provided for @barCouncil.
  ///
  /// In en, this message translates to:
  /// **'Bar council'**
  String get barCouncil;

  /// No description provided for @yearsOfExperience.
  ///
  /// In en, this message translates to:
  /// **'Years of experience'**
  String get yearsOfExperience;

  /// No description provided for @consultationFeeRupees.
  ///
  /// In en, this message translates to:
  /// **'Consultation fee in rupees'**
  String get consultationFeeRupees;

  /// No description provided for @courtsOnePerLine.
  ///
  /// In en, this message translates to:
  /// **'Courts, one per line'**
  String get courtsOnePerLine;

  /// No description provided for @courtTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep each line under 160 characters.'**
  String get courtTooLong;

  /// No description provided for @highlightsOnePerLine.
  ///
  /// In en, this message translates to:
  /// **'Case highlights, one per line (no client names)'**
  String get highlightsOnePerLine;

  /// No description provided for @officeAddress.
  ///
  /// In en, this message translates to:
  /// **'Office address'**
  String get officeAddress;

  /// No description provided for @officeHours.
  ///
  /// In en, this message translates to:
  /// **'Office hours'**
  String get officeHours;

  /// No description provided for @officePin.
  ///
  /// In en, this message translates to:
  /// **'Office location on map'**
  String get officePin;

  /// No description provided for @officePinBody.
  ///
  /// In en, this message translates to:
  /// **'Your current location will be shown publicly as your office. Do this only while you are at your office.'**
  String get officePinBody;

  /// No description provided for @pinPublished.
  ///
  /// In en, this message translates to:
  /// **'Citizens can see your office location.'**
  String get pinPublished;

  /// No description provided for @pinMissing.
  ///
  /// In en, this message translates to:
  /// **'No office location is shown. Distances use your city.'**
  String get pinMissing;

  /// No description provided for @publishPin.
  ///
  /// In en, this message translates to:
  /// **'Show my office location'**
  String get publishPin;

  /// No description provided for @updatePin.
  ///
  /// In en, this message translates to:
  /// **'Update to where I am now'**
  String get updatePin;

  /// No description provided for @removePin.
  ///
  /// In en, this message translates to:
  /// **'Hide my office location'**
  String get removePin;

  /// No description provided for @lawyerApplication.
  ///
  /// In en, this message translates to:
  /// **'Lawyer application'**
  String get lawyerApplication;

  /// No description provided for @applicationIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the details exactly as on your license. An admin checks them before citizens can find you.'**
  String get applicationIntro;

  /// No description provided for @submitReview.
  ///
  /// In en, this message translates to:
  /// **'Send for checking'**
  String get submitReview;

  /// No description provided for @resubmit.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get resubmit;

  /// No description provided for @applicationSent.
  ///
  /// In en, this message translates to:
  /// **'Sent for checking'**
  String get applicationSent;

  /// No description provided for @applicationPending.
  ///
  /// In en, this message translates to:
  /// **'Your details are being checked'**
  String get applicationPending;

  /// No description provided for @applicationPendingBody.
  ///
  /// In en, this message translates to:
  /// **'You can complete your profile now. Citizens cannot see it yet.'**
  String get applicationPendingBody;

  /// No description provided for @applicationRejected.
  ///
  /// In en, this message translates to:
  /// **'Not approved. Reason: {reason}'**
  String applicationRejected(String reason);

  /// No description provided for @openFullPolicy.
  ///
  /// In en, this message translates to:
  /// **'Open the web version'**
  String get openFullPolicy;

  /// No description provided for @policyCollectTitle.
  ///
  /// In en, this message translates to:
  /// **'What we collect'**
  String get policyCollectTitle;

  /// No description provided for @policyCollect.
  ///
  /// In en, this message translates to:
  /// **'Your login email, name, city and the phone numbers you add. Questions you ask while signed in. Requests and reports you send. For lawyers: license details, public profile, cases, updates, fees and client names they enter. We also keep the version and time of your consent.'**
  String get policyCollect;

  /// No description provided for @policyUseTitle.
  ///
  /// In en, this message translates to:
  /// **'How we use it'**
  String get policyUseTitle;

  /// No description provided for @policyUse.
  ///
  /// In en, this message translates to:
  /// **'Only to run the app: show your history, connect you with a lawyer you choose, check lawyers and review reports. No advertising, no tracking and no sale of data.'**
  String get policyUse;

  /// No description provided for @policyShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Who can see it'**
  String get policyShareTitle;

  /// No description provided for @policyShare.
  ///
  /// In en, this message translates to:
  /// **'A lawyer sees your name and request text when you send a request, and your number only if you allow it and they accept. A verified lawyer’s profile is public. Admins see lawyer applications, reports and total counts. Our hosting provider, Supabase, stores the data for us.'**
  String get policyShare;

  /// No description provided for @policyLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get policyLocationTitle;

  /// No description provided for @policyLocation.
  ///
  /// In en, this message translates to:
  /// **'Used on your phone only when you tap a location button. We never receive or store a citizen’s location. If you add it to the family SMS, it goes only to the person you send it to. A lawyer may choose to publish an office location.'**
  String get policyLocation;

  /// No description provided for @policyVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice and documents'**
  String get policyVoiceTitle;

  /// No description provided for @policyVoice.
  ///
  /// In en, this message translates to:
  /// **'When you tap Speak, your phone’s own speech service turns your voice into text. That service, often Google, may process the sound under its own policy. We never receive or store the recording. Documents you share go through the app you pick, not through us.'**
  String get policyVoice;

  /// No description provided for @policyStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Where and how long'**
  String get policyStoreTitle;

  /// No description provided for @policyStore.
  ///
  /// In en, this message translates to:
  /// **'Data is stored in Mumbai, India, sent over encrypted connections, and kept until you delete it or your account. Your language, emergency contact and downloaded articles are kept on your phone.'**
  String get policyStore;

  /// No description provided for @policyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleting your data'**
  String get policyDeleteTitle;

  /// No description provided for @policyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete saved questions or your whole account in Profile. We keep only: a lawyer’s own case record without the link to you, admin action records without your name, reports that are still open, and, for lawyers who were suspended or reported, the license number, bar council and number of reports.'**
  String get policyDelete;

  /// No description provided for @policyLegalTitle.
  ///
  /// In en, this message translates to:
  /// **'Legal information'**
  String get policyLegalTitle;

  /// No description provided for @policyLegal.
  ///
  /// In en, this message translates to:
  /// **'HaqSathi is not a government app and does not give legal advice. Articles come from the Constitution of Pakistan published by the National Assembly (na.gov.pk). Each summary names the person who reviewed it.'**
  String get policyLegal;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notificationsUnread.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Notifications} other{Notifications, {n} unread}}'**
  String notificationsUnread(int n);

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get noNotifications;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// No description provided for @notifyApplication.
  ///
  /// In en, this message translates to:
  /// **'Your lawyer application was checked'**
  String get notifyApplication;

  /// No description provided for @notifyReceived.
  ///
  /// In en, this message translates to:
  /// **'You have a new request'**
  String get notifyReceived;

  /// No description provided for @notifyDecided.
  ///
  /// In en, this message translates to:
  /// **'A lawyer answered your request'**
  String get notifyDecided;

  /// No description provided for @notifyCancelled.
  ///
  /// In en, this message translates to:
  /// **'A request was cancelled'**
  String get notifyCancelled;

  /// No description provided for @notifyCaseShared.
  ///
  /// In en, this message translates to:
  /// **'A lawyer shared a case with you'**
  String get notifyCaseShared;

  /// No description provided for @notifyWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'A lawyer stopped sharing a case'**
  String get notifyWithdrawn;

  /// No description provided for @notifyStage.
  ///
  /// In en, this message translates to:
  /// **'Your case moved to a new stage'**
  String get notifyStage;

  /// No description provided for @notifyUpdate.
  ///
  /// In en, this message translates to:
  /// **'There is a new update on your case'**
  String get notifyUpdate;

  /// No description provided for @adminOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get adminOverview;

  /// No description provided for @auditLog.
  ///
  /// In en, this message translates to:
  /// **'Action record'**
  String get auditLog;

  /// No description provided for @openReports.
  ///
  /// In en, this message translates to:
  /// **'Open reports'**
  String get openReports;

  /// No description provided for @allRequests.
  ///
  /// In en, this message translates to:
  /// **'All requests'**
  String get allRequests;

  /// No description provided for @questionsWeek.
  ///
  /// In en, this message translates to:
  /// **'Questions, last 7 days'**
  String get questionsWeek;

  /// No description provided for @lawyersByCity.
  ///
  /// In en, this message translates to:
  /// **'Verified lawyers by city'**
  String get lawyersByCity;

  /// No description provided for @topArticles.
  ///
  /// In en, this message translates to:
  /// **'Most matched articles'**
  String get topArticles;

  /// No description provided for @cityMissing.
  ///
  /// In en, this message translates to:
  /// **'No city'**
  String get cityMissing;

  /// No description provided for @lawyerVerification.
  ///
  /// In en, this message translates to:
  /// **'Check lawyers'**
  String get lawyerVerification;

  /// No description provided for @rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejected;

  /// No description provided for @suspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get suspended;

  /// No description provided for @nothingHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get nothingHere;

  /// No description provided for @reviewApplication.
  ///
  /// In en, this message translates to:
  /// **'Review application'**
  String get reviewApplication;

  /// No description provided for @submitted.
  ///
  /// In en, this message translates to:
  /// **'Sent on'**
  String get submitted;

  /// No description provided for @rejectionReason.
  ///
  /// In en, this message translates to:
  /// **'Rejection reason'**
  String get rejectionReason;

  /// No description provided for @suspensionReason.
  ///
  /// In en, this message translates to:
  /// **'Suspension reason'**
  String get suspensionReason;

  /// No description provided for @priorClosure.
  ///
  /// In en, this message translates to:
  /// **'An account with this license was deleted on {date}, with {n} reports not dismissed.'**
  String priorClosure(String date, int n);

  /// No description provided for @priorSuspended.
  ///
  /// In en, this message translates to:
  /// **'It was suspended.'**
  String get priorSuspended;

  /// No description provided for @verifyNote.
  ///
  /// In en, this message translates to:
  /// **'Check the license with the bar council outside the app before approving.'**
  String get verifyNote;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @approveBody.
  ///
  /// In en, this message translates to:
  /// **'Type the license number you confirmed with the bar council. It must match the one submitted.'**
  String get approveBody;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @reasonShown.
  ///
  /// In en, this message translates to:
  /// **'The lawyer will see this reason.'**
  String get reasonShown;

  /// No description provided for @suspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get suspend;

  /// No description provided for @suspendLawyer.
  ///
  /// In en, this message translates to:
  /// **'Suspend lawyer'**
  String get suspendLawyer;

  /// No description provided for @suspendBody.
  ///
  /// In en, this message translates to:
  /// **'The lawyer is hidden at once and cannot work on requests or cases. They will see your reason.'**
  String get suspendBody;

  /// No description provided for @reinstateListed.
  ///
  /// In en, this message translates to:
  /// **'Restore and show to citizens'**
  String get reinstateListed;

  /// No description provided for @reinstateHidden.
  ///
  /// In en, this message translates to:
  /// **'Restore but keep hidden'**
  String get reinstateHidden;

  /// No description provided for @reportOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get reportOpen;

  /// No description provided for @reportDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get reportDismissed;

  /// No description provided for @reportActed.
  ///
  /// In en, this message translates to:
  /// **'Action taken'**
  String get reportActed;

  /// No description provided for @dismissReport.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissReport;

  /// No description provided for @reportCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 report not dismissed} other{{n} reports not dismissed}}'**
  String reportCount(int n);

  /// No description provided for @decision.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get decision;

  /// No description provided for @reportsNote.
  ///
  /// In en, this message translates to:
  /// **'A report is not proof. Look into it before you suspend anyone.'**
  String get reportsNote;

  /// No description provided for @contentReview.
  ///
  /// In en, this message translates to:
  /// **'Content review'**
  String get contentReview;

  /// No description provided for @contentGateNote.
  ///
  /// In en, this message translates to:
  /// **'Citizens see only published content. Publish only after a qualified lawyer has reviewed it.'**
  String get contentGateNote;

  /// No description provided for @constitutionArticles.
  ///
  /// In en, this message translates to:
  /// **'Constitution articles'**
  String get constitutionArticles;

  /// No description provided for @importNeeded.
  ///
  /// In en, this message translates to:
  /// **'No articles yet. Run the import file described in docs/RELEASE.md.'**
  String get importNeeded;

  /// No description provided for @draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draft;

  /// No description provided for @published.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get published;

  /// No description provided for @withdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get withdrawn;

  /// No description provided for @hidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get hidden;

  /// No description provided for @versionNo.
  ///
  /// In en, this message translates to:
  /// **'Version {n}'**
  String versionNo(int n);

  /// No description provided for @writeGuide.
  ///
  /// In en, this message translates to:
  /// **'Write the guide'**
  String get writeGuide;

  /// No description provided for @openGuide.
  ///
  /// In en, this message translates to:
  /// **'Open the guide'**
  String get openGuide;

  /// No description provided for @guideFormat.
  ///
  /// In en, this message translates to:
  /// **'Start each heading with #, then write one step per line. Both languages are needed.'**
  String get guideFormat;

  /// No description provided for @summaryEnglish.
  ///
  /// In en, this message translates to:
  /// **'Simple summary (English)'**
  String get summaryEnglish;

  /// No description provided for @summaryUrdu.
  ///
  /// In en, this message translates to:
  /// **'Simple summary (Urdu)'**
  String get summaryUrdu;

  /// No description provided for @keywordsEnglish.
  ///
  /// In en, this message translates to:
  /// **'Search words (English), separated by commas'**
  String get keywordsEnglish;

  /// No description provided for @keywordsUrdu.
  ///
  /// In en, this message translates to:
  /// **'Search words (Urdu), separated by commas'**
  String get keywordsUrdu;

  /// No description provided for @saveNewDraft.
  ///
  /// In en, this message translates to:
  /// **'Save as new draft'**
  String get saveNewDraft;

  /// No description provided for @saveBeforePublish.
  ///
  /// In en, this message translates to:
  /// **'Save your changes before publishing.'**
  String get saveBeforePublish;

  /// No description provided for @publish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publish;

  /// No description provided for @publishBody.
  ///
  /// In en, this message translates to:
  /// **'The reviewer’s name is shown to everyone with this content.'**
  String get publishBody;

  /// No description provided for @reviewerName.
  ///
  /// In en, this message translates to:
  /// **'Reviewer’s full name'**
  String get reviewerName;

  /// No description provided for @reviewDate.
  ///
  /// In en, this message translates to:
  /// **'Date of review'**
  String get reviewDate;

  /// No description provided for @reviewerNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter the reviewer’s name and the review date.'**
  String get reviewerNeeded;

  /// No description provided for @publishConfirm.
  ///
  /// In en, this message translates to:
  /// **'Publish to everyone, as reviewed by {name}?'**
  String publishConfirm(String name);

  /// No description provided for @withdrawArticle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw from the app'**
  String get withdrawArticle;

  /// No description provided for @helpline.
  ///
  /// In en, this message translates to:
  /// **'Helpline'**
  String get helpline;

  /// No description provided for @addHelpline.
  ///
  /// In en, this message translates to:
  /// **'Add helpline'**
  String get addHelpline;

  /// No description provided for @nameEnglish.
  ///
  /// In en, this message translates to:
  /// **'Name (English)'**
  String get nameEnglish;

  /// No description provided for @nameUrdu.
  ///
  /// In en, this message translates to:
  /// **'Name (Urdu)'**
  String get nameUrdu;

  /// No description provided for @jurisdiction.
  ///
  /// In en, this message translates to:
  /// **'Area it covers'**
  String get jurisdiction;

  /// No description provided for @officialSource.
  ///
  /// In en, this message translates to:
  /// **'Official source link'**
  String get officialSource;

  /// No description provided for @sourceNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter an https:// link to the official source.'**
  String get sourceNeeded;

  /// No description provided for @numberVerified.
  ///
  /// In en, this message translates to:
  /// **'I checked this number'**
  String get numberVerified;

  /// No description provided for @numberVerifiedBody.
  ///
  /// In en, this message translates to:
  /// **'Checked today against the official source.'**
  String get numberVerifiedBody;

  /// No description provided for @showInApp.
  ///
  /// In en, this message translates to:
  /// **'Show to citizens'**
  String get showInApp;

  /// No description provided for @articleBadge.
  ///
  /// In en, this message translates to:
  /// **'ART.'**
  String get articleBadge;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @heroLine.
  ///
  /// In en, this message translates to:
  /// **'Your rights, in words you understand.'**
  String get heroLine;

  /// No description provided for @guestBody.
  ///
  /// In en, this message translates to:
  /// **'Read your rights and the emergency guide'**
  String get guestBody;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// No description provided for @joinAs.
  ///
  /// In en, this message translates to:
  /// **'Account for'**
  String get joinAs;

  /// No description provided for @pashtoWelcome.
  ///
  /// In en, this message translates to:
  /// **'Pakhair raghlay'**
  String get pashtoWelcome;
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
