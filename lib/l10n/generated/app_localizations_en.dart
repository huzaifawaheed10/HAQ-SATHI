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
}
