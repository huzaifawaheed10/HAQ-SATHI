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
}
