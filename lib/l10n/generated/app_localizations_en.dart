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
      'The app was built without its connection settings. Please install the latest version.';

  @override
  String get bootstrapWrongProject =>
      'This copy of the app is not set up correctly. Please install the latest version.';

  @override
  String get bootstrapWrongKey =>
      'This copy of the app has a wrong connection key. Please install the latest version.';

  @override
  String get bootstrapInitFailed =>
      'HaqSathi could not start. Close the app and open it again.';

  @override
  String get tabRights => 'Rights';

  @override
  String get tabEmergency => 'Emergency';

  @override
  String get tabLawyers => 'Lawyers';

  @override
  String get tabRequests => 'Requests';

  @override
  String get tabCases => 'Cases';

  @override
  String get tabContent => 'Content';

  @override
  String get history => 'History';

  @override
  String get historyTitle => 'Your history';

  @override
  String get earnings => 'Earnings';

  @override
  String get profile => 'Profile';

  @override
  String get reports => 'Reports';

  @override
  String get loading => 'Loading';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get done => 'Done';

  @override
  String get delete => 'Delete';

  @override
  String get deleted => 'Deleted';

  @override
  String get edit => 'Edit';

  @override
  String get clear => 'Clear';

  @override
  String get reset => 'Reset';

  @override
  String get stop => 'Stop';

  @override
  String get required => 'This is required';

  @override
  String get any => 'Any';

  @override
  String get status => 'Status';

  @override
  String get reason => 'Reason';

  @override
  String get phone => 'Phone';

  @override
  String get email => 'Email';

  @override
  String get city => 'City';

  @override
  String get account => 'Account';

  @override
  String get settings => 'Settings';

  @override
  String get notAdvice =>
      'General legal information, not legal advice. For your own case, speak to a lawyer.';

  @override
  String get errorTitle => 'That did not work';

  @override
  String get errorOffline =>
      'No connection to HaqSathi. Check your internet and try again.';

  @override
  String get errorPermission => 'Your account is not allowed to do this.';

  @override
  String get errorInvalid =>
      'Something you entered was not accepted. Check it and try again.';

  @override
  String get errorConflict =>
      'This has changed since you opened it. Refresh and try again.';

  @override
  String get errorRateLimited => 'Too many tries. Wait a little and try again.';

  @override
  String get errorCredentials => 'The email or password is wrong.';

  @override
  String get errorEmailNotConfirmed =>
      'This account is not active yet. Please try again later.';

  @override
  String get errorEmailTaken =>
      'This email already has an account. Sign in instead.';

  @override
  String get errorWeakPassword => 'Choose a stronger password.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get noAppFound => 'No app on this phone can open this.';

  @override
  String get offlineNote =>
      'You are offline. Showing the information saved on this phone.';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get createAccount => 'Create account';

  @override
  String get newHere => 'New here? Create an account';

  @override
  String get haveAccount => 'Already have an account? Sign in';

  @override
  String get fullName => 'Full name';

  @override
  String get password => 'Password';

  @override
  String get newPassword => 'New password';

  @override
  String get passwordRule => 'Use at least 8 characters.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get enterEmailFirst => 'Enter your email first.';

  @override
  String get invalidEmail => 'Enter a valid email.';

  @override
  String get resetSent =>
      'If this email has an account, a reset link is on its way.';

  @override
  String get continueGoogle => 'Continue with Google';

  @override
  String get continueFacebook => 'Continue with Facebook';

  @override
  String get continueGuest => 'Continue without an account';

  @override
  String get roleCitizen => 'Citizen';

  @override
  String get roleLawyer => 'Lawyer';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get lawyerSignUpNote =>
      'After you sign in, send your license details. You appear to citizens only after an admin checks them.';

  @override
  String get phonePromise =>
      'Your phone number stays hidden until you choose to share it.';

  @override
  String get signInNeeded => 'Sign in to use this';

  @override
  String get signInNeededBody =>
      'Requests, reports and saved history need a citizen account.';

  @override
  String signedInWith(String name) {
    return 'Signed in with $name';
  }

  @override
  String get deactivatedTitle => 'This account is switched off';

  @override
  String get deactivatedBody =>
      'You can still read public information after signing out, or delete the account.';

  @override
  String get openRights => 'Open rights information';

  @override
  String get consentTitle => 'Privacy & Safety';

  @override
  String get consentAccept => 'Accept and continue';

  @override
  String get consentDecline => 'Decline';

  @override
  String get updateForConsent =>
      'Please update the app to read and accept the latest privacy terms.';

  @override
  String get readPolicy => 'Read the privacy policy';

  @override
  String get consent1Title => 'Information, not advice';

  @override
  String get consent1 =>
      'HaqSathi provides general legal information, not legal advice. It does not replace advice from a lawyer.';

  @override
  String get consent2Title => 'What “Verified” means';

  @override
  String get consent2 =>
      'We review the bar and licence credentials submitted by lawyers before displaying “Verified”. This review does not guarantee a lawyer’s advice, conduct, availability or case outcome.';

  @override
  String get consent3Title => 'Your location';

  @override
  String get consent3 =>
      'We do not store or upload citizens’ GPS coordinates. If you choose nearby discovery, your device uses your location for that action. No location is sent automatically. A lawyer’s office pin is displayed only if that lawyer separately chooses to share it.';

  @override
  String get consent4Title => 'Your name and phone number';

  @override
  String get consent4 =>
      'When you send a request, the lawyer sees your name and what you wrote. Your phone number is available in HaqSathi only after a consultation is accepted and you separately choose to share it. You may withdraw that permission to block future in-app access. The other person may already have seen or copied your number.';

  @override
  String get consent5Title => 'Shared cases';

  @override
  String get consent5 =>
      'A lawyer may share a case only with its selected client and through a separate choice. The client sees only the shared case details and updates. Private notes, fees, reminders and internal client details remain private. The lawyer may stop future sharing; the client keeps history already shared and may have saved or copied it.';

  @override
  String get consent6Title => 'Record of your choice';

  @override
  String get consent6 =>
      'We record the consent version and time. When the required consent changes, you must accept the new version before using features that require consent. You may decline; consent-gated account, request, contact and case-sharing features will be unavailable.';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteForever =>
      'This is permanent. A deleted account cannot be brought back.';

  @override
  String get deleteRemovedTitle => 'What is erased';

  @override
  String get deleteRemoved1 => 'Your login, name, city and phone numbers';

  @override
  String get deleteRemoved2 => 'Your saved questions and notifications';

  @override
  String get deleteRemoved3 => 'Your requests and the text in them';

  @override
  String get deleteRemovedLawyer =>
      'Your lawyer profile and all your cases, including cases shared with clients';

  @override
  String get deleteKeptTitle => 'What is kept';

  @override
  String get deleteKept1 =>
      'A lawyer’s own case record, without the link to your account. It may still hold what the lawyer wrote.';

  @override
  String get deleteKept2 =>
      'Admin action records without your name, and a report you made while it is still open';

  @override
  String get deleteKeptLawyer =>
      'If you were suspended or had reports against you: your license number, bar council, and the number of reports';

  @override
  String get deleteUnderstand => 'I understand that this cannot be undone.';

  @override
  String get deleteConfirm =>
      'Delete your account and everything listed above now?';

  @override
  String get deleteDone => 'Your account was deleted.';

  @override
  String get deleteAdminNote =>
      'Admin accounts cannot be deleted here. The team must remove admin access first.';

  @override
  String get emergencyBanner => 'Arrested or detained?';

  @override
  String get emergencyBannerBody => 'Open the emergency guide';

  @override
  String get describeSituation => 'What happened?';

  @override
  String get describeHint =>
      'Write in English or Urdu. Do not add names or ID numbers.';

  @override
  String get describeFirst => 'Write a few words about it first.';

  @override
  String get speak => 'Speak';

  @override
  String get speechUnavailable =>
      'Voice input is not available. Please type instead.';

  @override
  String get findMyRights => 'Find my rights';

  @override
  String get questionNotSaved =>
      'The answer is shown, but the question was not saved to your history.';

  @override
  String get noMatch => 'No matching article found';

  @override
  String get noMatchBody =>
      'This does not mean you have no rights. Try other words, or ask a lawyer.';

  @override
  String resultsFor(String question) {
    return 'Results for “$question”';
  }

  @override
  String get findLawyer => 'Find a lawyer';

  @override
  String get browseByArticle => 'Browse by article';

  @override
  String get noArticlesYet =>
      'Articles appear here after a lawyer has reviewed them.';

  @override
  String articleShort(String number) {
    return 'Art. $number';
  }

  @override
  String articleTitle(String number) {
    return 'Article $number';
  }

  @override
  String get articleMissing => 'This article is not available';

  @override
  String basedOnArticle(String number) {
    return 'Article $number, Constitution of Pakistan';
  }

  @override
  String get listen => 'Listen';

  @override
  String get noVoice => 'This phone has no voice for this language.';

  @override
  String get exactText => 'Exact official text';

  @override
  String reviewedBy(String name) {
    return 'Reviewed by $name';
  }

  @override
  String sourceLabel(String edition) {
    return 'Source: Constitution of Pakistan, $edition';
  }

  @override
  String sourceLabelPage(String edition, String page) {
    return 'Source: Constitution of Pakistan, $edition, page $page';
  }

  @override
  String get arrestGuide => 'Arrest guide';

  @override
  String get guidePending =>
      'The step-by-step guide will appear here after a lawyer has reviewed it.';

  @override
  String get familyAlert => 'Alert your family';

  @override
  String get emergencyContact => 'Emergency contact';

  @override
  String get addLocation => 'Add my location';

  @override
  String get addLocationBody => 'Used once for this message. Not stored.';

  @override
  String get openFilledSms => 'Write the SMS for me';

  @override
  String get familyAlertMessage =>
      'I need help. I may have been arrested or detained. Please contact me and a lawyer.';

  @override
  String get myLocation => 'My location';

  @override
  String smsPreviewTo(String phone) {
    return 'SMS to $phone';
  }

  @override
  String get locationNotAdded => '(Your location could not be added.)';

  @override
  String get smsYouSend =>
      'Your SMS app opens next. The message goes only when you press Send there.';

  @override
  String get openSms => 'Open SMS';

  @override
  String get invalidPhone => 'Enter a valid phone number.';

  @override
  String get helplines => 'Helplines';

  @override
  String get noHelplines => 'No checked helpline is available yet.';

  @override
  String callNumber(String phone) {
    return 'Call $phone';
  }

  @override
  String get keyArticles => 'Your rights if arrested';

  @override
  String get findLawyerTitle => 'Find a lawyer';

  @override
  String get allCities => 'All cities';

  @override
  String get chooseCity => 'Choose city';

  @override
  String get searchLawyer => 'Name, court or type of case';

  @override
  String get filter => 'Filter';

  @override
  String get filterBy => 'Filter by';

  @override
  String get noEmergencyNote =>
      'Lawyers reply when they can. For danger right now, use the Emergency tab.';

  @override
  String get topCategories => 'Type of case';

  @override
  String get nearMe => 'Lawyers near me';

  @override
  String get usingLocation => 'Sorted by distance from you';

  @override
  String get locationOff => 'Location is not available';

  @override
  String get locationOffBody => 'You can still choose your city.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get findingLawyers => 'Finding lawyers…';

  @override
  String get noLawyers => 'No lawyers found';

  @override
  String get noLawyersBody => 'Try another city or fewer filters.';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String lawyersFound(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lawyers',
      one: '1 lawyer',
    );
    return '$_temp0';
  }

  @override
  String kmAway(String km) {
    return '$km km away';
  }

  @override
  String kmAwayAbout(String km) {
    return 'about $km km';
  }

  @override
  String get noFeeSet => 'Ask about fee';

  @override
  String get freeCases => 'Takes free cases';

  @override
  String yearsExperience(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n years of experience',
      one: '1 year of experience',
    );
    return '$_temp0';
  }

  @override
  String yearsShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String get available => 'Available';

  @override
  String get notAvailable => 'Not available now';

  @override
  String get sendRequest => 'Send request';

  @override
  String get workExperience => 'Experience';

  @override
  String get expUnder1 => 'Under 1 year';

  @override
  String expRange(String from, String to) {
    return '$from–$to years';
  }

  @override
  String get exp15 => '15+ years';

  @override
  String get distance => 'Distance';

  @override
  String get distanceNeedsPlace =>
      'Choose a city or use “Lawyers near me” first.';

  @override
  String km(String n) {
    return '$n km';
  }

  @override
  String get consultationFee => 'Consultation fee';

  @override
  String get anyFee => 'Any fee';

  @override
  String upTo(String amount) {
    return 'Up to $amount';
  }

  @override
  String rupees(String amount) {
    return 'Rs $amount';
  }

  @override
  String get category => 'Type of case';

  @override
  String get language => 'Language';

  @override
  String get languages => 'Languages';

  @override
  String get freeOnly => 'Takes free cases only';

  @override
  String get availableNow => 'Available now';

  @override
  String get applyFilters => 'Show lawyers';

  @override
  String get lawyerUnlisted => 'This lawyer is no longer listed';

  @override
  String get verified => 'Verified';

  @override
  String get verifiedAdvocate => 'Verified advocate';

  @override
  String get advocateProfile => 'Lawyer profile';

  @override
  String get experience => 'Experience';

  @override
  String get about => 'About';

  @override
  String get practiceAreas => 'Practice areas';

  @override
  String get courts => 'Courts';

  @override
  String get courtsLanguages => 'Courts and languages';

  @override
  String get education => 'Education';

  @override
  String get caseHighlights => 'Case highlights';

  @override
  String get highlightsNote =>
      'Written by the lawyer. HaqSathi has not checked these.';

  @override
  String get office => 'Office';

  @override
  String get getDirections => 'Get directions';

  @override
  String get reportLawyer => 'Report this lawyer';

  @override
  String get reason1 => 'Asked for money outside the agreed fee';

  @override
  String get reason2 => 'Rude or unprofessional';

  @override
  String get reason3 => 'Fake or wrong information';

  @override
  String get reason4 => 'Something else';

  @override
  String get detailsOptional => 'Details (optional)';

  @override
  String get whatHappened => 'What happened?';

  @override
  String get reportNote =>
      'Only admins read reports. The lawyer is not told who reported.';

  @override
  String reportConfirm(String name) {
    return 'Send this report about $name?';
  }

  @override
  String get sendToAdmin => 'Send to admin';

  @override
  String get reportSent => 'Report sent';

  @override
  String get purpose => 'Purpose';

  @override
  String get purposeEmergency => 'Emergency';

  @override
  String get purposeLegal => 'Legal problem';

  @override
  String get purposeConsult => 'Consultation';

  @override
  String get describeQuestion => 'Describe your problem';

  @override
  String get matchedRights => 'Rights from your last search';

  @override
  String get sharePhoneIfAccepted => 'Share my phone if accepted';

  @override
  String get addPhoneFirst => 'Add your phone number in your profile first.';

  @override
  String get addPhone => 'Add phone number';

  @override
  String get requestNote =>
      'The lawyer sees your name and this text. Your number is shared only if you switch it on and the lawyer accepts.';

  @override
  String get whatNext => 'What happens next';

  @override
  String get requestNext1 => 'The lawyer reads your request.';

  @override
  String get requestNext2 => 'They accept or decline. You see it in History.';

  @override
  String get requestNext3 =>
      'After acceptance, you can contact each other if a number was shared.';

  @override
  String get requestSent => 'Request sent';

  @override
  String requestSentBody(String name) {
    return '$name can now read it. Open History to see the answer.';
  }

  @override
  String get viewHistory => 'Open history';

  @override
  String get backToLawyers => 'Back to lawyers';

  @override
  String get statusSent => 'Waiting';

  @override
  String get statusAccepted => 'Accepted';

  @override
  String get statusDeclined => 'Declined';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get tabNew => 'New';

  @override
  String get noRequests => 'No requests here';

  @override
  String get noRequestsBody => 'A complete profile helps citizens choose you.';

  @override
  String get completeProfile => 'Complete your profile';

  @override
  String get availableForRequests => 'Available for requests';

  @override
  String get takeFreeCases => 'I take free cases';

  @override
  String get acceptRequest => 'Accept request';

  @override
  String get accept => 'Accept';

  @override
  String get decline => 'Decline';

  @override
  String get declineConfirm =>
      'Decline this request? This cannot be changed later.';

  @override
  String shareMyPhoneWith(String name) {
    return 'Share my phone with $name';
  }

  @override
  String get unnamedCitizen => 'Citizen';

  @override
  String get createCase => 'Create a case';

  @override
  String get call => 'Call';

  @override
  String get whatsApp => 'WhatsApp';

  @override
  String get phoneNotShared => 'No phone number is shared.';

  @override
  String get shareDocument => 'Share a document';

  @override
  String shareDocumentBody(String name) {
    return 'Choose a PDF or photo, then pick the app and the chat with $name yourself. HaqSathi does not store the file.';
  }

  @override
  String get chooseFile => 'Choose file';

  @override
  String get stopSharing => 'Stop sharing';

  @override
  String get stopSharingPhone => 'Stop sharing my phone';

  @override
  String get stopSharingPhoneBody =>
      'This blocks future in-app access to your number. It cannot remove a number the other person already saw or copied.';

  @override
  String get upcomingDates => 'Upcoming dates';

  @override
  String get myRequests => 'My requests';

  @override
  String get noRequestsCitizen => 'You have not sent a request yet.';

  @override
  String get savedQuestions => 'Saved questions';

  @override
  String get noQuestions => 'Questions you ask while signed in are saved here.';

  @override
  String get deleteQuestion => 'Delete this question from your history?';

  @override
  String get documentsNote =>
      'Documents are shared through your own apps and are never stored in HaqSathi.';

  @override
  String get myCases => 'My cases';

  @override
  String get newCase => 'New';

  @override
  String get newCaseTitle => 'New case';

  @override
  String get editCase => 'Edit case';

  @override
  String get caseTitle => 'Case';

  @override
  String get caseMissing => 'This case is not available';

  @override
  String get noCases => 'No cases yet';

  @override
  String get noCasesBody => 'Add a case to track its stage, hearing and fee.';

  @override
  String get visibilityNote =>
      'Clients see a case only if you share it. They never see fees, private notes or reminders.';

  @override
  String clientIs(String name) {
    return 'Client: $name';
  }

  @override
  String get client => 'Client';

  @override
  String get clientName => 'Client name';

  @override
  String get lawyer => 'Lawyer';

  @override
  String get court => 'Court';

  @override
  String get courtPlace => 'Court and city';

  @override
  String get caseType => 'Case type';

  @override
  String get caseTitleField => 'Case title';

  @override
  String get civil => 'Civil';

  @override
  String get hearing => 'Next hearing';

  @override
  String get hearingDateTime => 'Hearing date and time';

  @override
  String get chooseDate => 'Choose date';

  @override
  String get remindMe => 'Remind me';

  @override
  String get noReminder => 'No reminder';

  @override
  String get remindHour => '1 hour before';

  @override
  String get remind2Hours => '2 hours before';

  @override
  String get remindDay => '1 day before';

  @override
  String get remind2Days => '2 days before';

  @override
  String get reminderTitle => 'Court hearing reminder';

  @override
  String get savedNoReminder =>
      'Saved. Allow notifications in phone settings to get the reminder.';

  @override
  String nextHearing(String date) {
    return 'Next hearing: $date';
  }

  @override
  String get linkClient => 'Accepted client (optional)';

  @override
  String get noLinkedClient => 'No linked client';

  @override
  String get shareCase => 'Share this case with the client';

  @override
  String get shareCaseBody =>
      'They see the title, court, stage, hearing and shared updates.';

  @override
  String get freeCase => 'Free case (pro bono)';

  @override
  String get feeRupees => 'Fee in rupees';

  @override
  String get invalidFee => 'Enter an amount in rupees.';

  @override
  String get invalidNumber => 'Enter a valid number.';

  @override
  String get privateNotes => 'Private notes';

  @override
  String get privateNotesOnly => 'Private notes (only you see these)';

  @override
  String get saveCase => 'Save case';

  @override
  String get stageFiled => 'Filed';

  @override
  String get stageHearing => 'Hearing';

  @override
  String get stageEvidence => 'Evidence';

  @override
  String get stageArguments => 'Arguments';

  @override
  String get stageJudgment => 'Judgment';

  @override
  String get stageClosed => 'Closed';

  @override
  String stageOf(String stage, String step, String total) {
    return '$stage (step $step of $total)';
  }

  @override
  String get progressNote =>
      'The bar shows the stage of the case. It does not predict the result.';

  @override
  String moveTo(String stage) {
    return 'Move to $stage';
  }

  @override
  String get moveStageBody =>
      'A case moves forward one step at a time and cannot go back.';

  @override
  String get closeCaseBody => 'A closed case cannot be reopened or edited.';

  @override
  String get fee => 'Fee';

  @override
  String feeIs(String amount) {
    return 'Fee: $amount';
  }

  @override
  String get paid => 'Paid';

  @override
  String get unpaid => 'Unpaid';

  @override
  String get free => 'Free';

  @override
  String get markPaid => 'Mark as paid';

  @override
  String get markPaidBody =>
      'Mark the full fee as received? This cannot be changed later.';

  @override
  String get noPaymentsNote =>
      'HaqSathi only keeps your record. It does not take or send money.';

  @override
  String get clientSharing => 'Client access';

  @override
  String sharedWith(String name) {
    return 'Shared with $name';
  }

  @override
  String get notShared => 'Only you can see this case.';

  @override
  String get sharingEnded => 'Sharing has ended.';

  @override
  String get sharingEndedBody =>
      'The lawyer stopped sharing. You keep what was shared before, but get no new updates.';

  @override
  String get stopSharingCase => 'Stop sharing this case';

  @override
  String get stopSharingCaseBody =>
      'Stop sharing this case? The client will keep the history and updates already shared and may have saved or copied them. No future case changes or updates will be shared.';

  @override
  String get quickUpdate => 'Quick update';

  @override
  String get updateText => 'Update';

  @override
  String get writeUpdate => 'Write the update first.';

  @override
  String get visibleToClient => 'Visible to client';

  @override
  String get onlyYou => 'Only you';

  @override
  String get shareNeeded => 'This case is not shared with a client.';

  @override
  String get postUpdate => 'Post update';

  @override
  String get timeline => 'Updates';

  @override
  String get noUpdates => 'No updates yet.';

  @override
  String latestUpdate(String text) {
    return 'Latest: $text';
  }

  @override
  String get sharedOn => 'Shared on';

  @override
  String get allTime => 'All time';

  @override
  String get thisMonth => 'This month';

  @override
  String get moneyReceived => 'Received';

  @override
  String get stillToReceive => 'Still to receive';

  @override
  String get total => 'Total';

  @override
  String get averageFee => 'Average fee';

  @override
  String get completedCases => 'Completed cases';

  @override
  String get freeProBono => 'Free cases';

  @override
  String get moneyByMonth => 'Money by month';

  @override
  String get due => 'Due';

  @override
  String chartTop(String amount) {
    return 'Tallest bar: $amount';
  }

  @override
  String monthSummary(String month, String paid, String due) {
    return '$month: received $paid, due $due';
  }

  @override
  String get noMoneyYet => 'No fees recorded in these months.';

  @override
  String get doneAndPending => 'Done and pending';

  @override
  String get completed => 'Completed';

  @override
  String get pending => 'Pending';

  @override
  String get casesByType => 'Cases by type';

  @override
  String get casesByCourt => 'Cases by court';

  @override
  String caseCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n cases',
      one: '1 case',
    );
    return '$_temp0';
  }

  @override
  String get earningsNote =>
      'These figures come from the fees you entered. Only you can see them.';

  @override
  String get myProfile => 'My profile';

  @override
  String get profileSettings => 'Profile and settings';

  @override
  String get phoneShared => 'Phone (shared only when you allow)';

  @override
  String get saveProfile => 'Save profile';

  @override
  String activitySummary(int n, int m) {
    return '$n requests · $m saved questions';
  }

  @override
  String get storedNote =>
      'We store your profile, requests and saved questions. We never store your GPS location, voice or documents.';

  @override
  String get deleteHistory => 'Delete saved questions';

  @override
  String get deleteHistoryBody =>
      'Delete all your saved questions? This cannot be undone.';

  @override
  String get iAmLawyer => 'I am a lawyer';

  @override
  String get textSize => 'Text size';

  @override
  String get normal => 'Normal';

  @override
  String get large => 'Large';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get contactSupport => 'Contact support';

  @override
  String get licences => 'Open-source licences';

  @override
  String get sharingControls => 'What I share';

  @override
  String get sharingIntro =>
      'Everything you share now. You can stop any of it.';

  @override
  String get nothingShared => 'You are not sharing anything';

  @override
  String sharedPhoneWith(String name) {
    return 'Phone shared with $name';
  }

  @override
  String sharedCaseWith(String name) {
    return 'Case shared with $name';
  }

  @override
  String since(String date) {
    return 'Since $date';
  }

  @override
  String get suspendedTitle => 'Account suspended';

  @override
  String suspendedBody(String reason) {
    return 'You are hidden from citizens and cannot work on requests or cases. Reason: $reason';
  }

  @override
  String get licenseVerified => 'License verified';

  @override
  String get licenseLocked =>
      'Checked details can only be changed by an admin.';

  @override
  String get licenseNumber => 'License number';

  @override
  String get barCouncil => 'Bar council';

  @override
  String get yearsOfExperience => 'Years of experience';

  @override
  String get consultationFeeRupees => 'Consultation fee in rupees';

  @override
  String get courtsOnePerLine => 'Courts, one per line';

  @override
  String get courtTooLong => 'Keep each line under 160 characters.';

  @override
  String get highlightsOnePerLine =>
      'Case highlights, one per line (no client names)';

  @override
  String get officeAddress => 'Office address';

  @override
  String get officeHours => 'Office hours';

  @override
  String get officePin => 'Office location on map';

  @override
  String get officePinBody =>
      'Your current location will be shown publicly as your office. Do this only while you are at your office.';

  @override
  String get pinPublished => 'Citizens can see your office location.';

  @override
  String get pinMissing =>
      'No office location is shown. Distances use your city.';

  @override
  String get publishPin => 'Show my office location';

  @override
  String get updatePin => 'Update to where I am now';

  @override
  String get removePin => 'Hide my office location';

  @override
  String get lawyerApplication => 'Lawyer application';

  @override
  String get applicationIntro =>
      'Enter the details exactly as on your license. An admin checks them before citizens can find you.';

  @override
  String get submitReview => 'Send for checking';

  @override
  String get resubmit => 'Send again';

  @override
  String get applicationSent => 'Sent for checking';

  @override
  String get applicationPending => 'Your details are being checked';

  @override
  String get applicationPendingBody =>
      'You can complete your profile now. Citizens cannot see it yet.';

  @override
  String applicationRejected(String reason) {
    return 'Not approved. Reason: $reason';
  }

  @override
  String get openFullPolicy => 'Open the web version';

  @override
  String get policyCollectTitle => 'What we collect';

  @override
  String get policyCollect =>
      'Your login email, name, city and the phone numbers you add. Questions you ask while signed in. Requests and reports you send. For lawyers: license details, public profile, cases, updates, fees and client names they enter. We also keep the version and time of your consent.';

  @override
  String get policyUseTitle => 'How we use it';

  @override
  String get policyUse =>
      'Only to run the app: show your history, connect you with a lawyer you choose, check lawyers and review reports. No advertising, no tracking and no sale of data.';

  @override
  String get policyShareTitle => 'Who can see it';

  @override
  String get policyShare =>
      'A lawyer sees your name and request text when you send a request, and your number only if you allow it and they accept. A verified lawyer’s profile is public. Admins see lawyer applications, reports and total counts. Our hosting provider, Supabase, stores the data for us.';

  @override
  String get policyLocationTitle => 'Location';

  @override
  String get policyLocation =>
      'Used on your phone only when you tap a location button. We never receive or store a citizen’s location. If you add it to the family SMS, it goes only to the person you send it to. A lawyer may choose to publish an office location.';

  @override
  String get policyVoiceTitle => 'Voice and documents';

  @override
  String get policyVoice =>
      'When you tap Speak, your phone’s own speech service turns your voice into text. That service, often Google, may process the sound under its own policy. We never receive or store the recording. Documents you share go through the app you pick, not through us.';

  @override
  String get policyStoreTitle => 'Where and how long';

  @override
  String get policyStore =>
      'Data is stored in Mumbai, India, sent over encrypted connections, and kept until you delete it or your account. Your language, emergency contact and downloaded articles are kept on your phone.';

  @override
  String get policyDeleteTitle => 'Deleting your data';

  @override
  String get policyDelete =>
      'Delete saved questions or your whole account in Profile. We keep only: a lawyer’s own case record without the link to you, admin action records without your name, reports that are still open, and, for lawyers who were suspended or reported, the license number, bar council and number of reports.';

  @override
  String get policyLegalTitle => 'Legal information';

  @override
  String get policyLegal =>
      'HaqSathi is not a government app and does not give legal advice. Articles come from the Constitution of Pakistan published by the National Assembly (na.gov.pk). Each summary names the person who reviewed it.';

  @override
  String get notifications => 'Notifications';

  @override
  String notificationsUnread(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Notifications, $n unread',
      zero: 'Notifications',
    );
    return '$_temp0';
  }

  @override
  String get noNotifications => 'No notifications';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get notifyApplication => 'Your lawyer application was checked';

  @override
  String get notifyReceived => 'You have a new request';

  @override
  String get notifyDecided => 'A lawyer answered your request';

  @override
  String get notifyCancelled => 'A request was cancelled';

  @override
  String get notifyCaseShared => 'A lawyer shared a case with you';

  @override
  String get notifyWithdrawn => 'A lawyer stopped sharing a case';

  @override
  String get notifyStage => 'Your case moved to a new stage';

  @override
  String get notifyUpdate => 'There is a new update on your case';

  @override
  String get adminOverview => 'Overview';

  @override
  String get auditLog => 'Action record';

  @override
  String get openReports => 'Open reports';

  @override
  String get allRequests => 'All requests';

  @override
  String get questionsWeek => 'Questions, last 7 days';

  @override
  String get lawyersByCity => 'Verified lawyers by city';

  @override
  String get topArticles => 'Most matched articles';

  @override
  String get cityMissing => 'No city';

  @override
  String get lawyerVerification => 'Check lawyers';

  @override
  String get rejected => 'Rejected';

  @override
  String get suspended => 'Suspended';

  @override
  String get nothingHere => 'Nothing here';

  @override
  String get reviewApplication => 'Review application';

  @override
  String get submitted => 'Sent on';

  @override
  String get rejectionReason => 'Rejection reason';

  @override
  String get suspensionReason => 'Suspension reason';

  @override
  String priorClosure(String date, int n) {
    return 'An account with this license was deleted on $date, with $n reports not dismissed.';
  }

  @override
  String get priorSuspended => 'It was suspended.';

  @override
  String get verifyNote =>
      'Check the license with the bar council outside the app before approving.';

  @override
  String get approve => 'Approve';

  @override
  String get approveBody =>
      'Type the license number you confirmed with the bar council. It must match the one submitted.';

  @override
  String get reject => 'Reject';

  @override
  String get reasonShown => 'The lawyer will see this reason.';

  @override
  String get suspend => 'Suspend';

  @override
  String get suspendLawyer => 'Suspend lawyer';

  @override
  String get suspendBody =>
      'The lawyer is hidden at once and cannot work on requests or cases. They will see your reason.';

  @override
  String get reinstateListed => 'Restore and show to citizens';

  @override
  String get reinstateHidden => 'Restore but keep hidden';

  @override
  String get reportOpen => 'Open';

  @override
  String get reportDismissed => 'Dismissed';

  @override
  String get reportActed => 'Action taken';

  @override
  String get dismissReport => 'Dismiss';

  @override
  String reportCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n reports not dismissed',
      one: '1 report not dismissed',
    );
    return '$_temp0';
  }

  @override
  String get decision => 'Decision';

  @override
  String get reportsNote =>
      'A report is not proof. Look into it before you suspend anyone.';

  @override
  String get contentReview => 'Content review';

  @override
  String get contentGateNote =>
      'Citizens see only published content. Publish only after a qualified lawyer has reviewed it.';

  @override
  String get constitutionArticles => 'Constitution articles';

  @override
  String get importNeeded =>
      'No articles yet. Run the import file described in docs/RELEASE.md.';

  @override
  String get draft => 'Draft';

  @override
  String get published => 'Published';

  @override
  String get withdrawn => 'Withdrawn';

  @override
  String get hidden => 'Hidden';

  @override
  String versionNo(int n) {
    return 'Version $n';
  }

  @override
  String get writeGuide => 'Write the guide';

  @override
  String get openGuide => 'Open the guide';

  @override
  String get guideFormat =>
      'Start each heading with #, then write one step per line. Both languages are needed.';

  @override
  String get summaryEnglish => 'Simple summary (English)';

  @override
  String get summaryUrdu => 'Simple summary (Urdu)';

  @override
  String get keywordsEnglish => 'Search words (English), separated by commas';

  @override
  String get keywordsUrdu => 'Search words (Urdu), separated by commas';

  @override
  String get saveNewDraft => 'Save as new draft';

  @override
  String get saveBeforePublish => 'Save your changes before publishing.';

  @override
  String get publish => 'Publish';

  @override
  String get publishBody =>
      'The reviewer’s name is shown to everyone with this content.';

  @override
  String get reviewerName => 'Reviewer’s full name';

  @override
  String get reviewDate => 'Date of review';

  @override
  String get reviewerNeeded => 'Enter the reviewer’s name and the review date.';

  @override
  String publishConfirm(String name) {
    return 'Publish to everyone, as reviewed by $name?';
  }

  @override
  String get withdrawArticle => 'Withdraw from the app';

  @override
  String get helpline => 'Helpline';

  @override
  String get addHelpline => 'Add helpline';

  @override
  String get nameEnglish => 'Name (English)';

  @override
  String get nameUrdu => 'Name (Urdu)';

  @override
  String get jurisdiction => 'Area it covers';

  @override
  String get officialSource => 'Official source link';

  @override
  String get sourceNeeded => 'Enter an https:// link to the official source.';

  @override
  String get numberVerified => 'I checked this number';

  @override
  String get numberVerifiedBody => 'Checked today against the official source.';

  @override
  String get showInApp => 'Show to citizens';

  @override
  String get articleBadge => 'ART.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get heroLine => 'Your rights, in words you understand.';

  @override
  String get guestBody => 'Read your rights and the emergency guide';

  @override
  String get orDivider => 'or';

  @override
  String get joinAs => 'Account for';

  @override
  String get pashtoWelcome => 'Pakhair raghlay';
}
