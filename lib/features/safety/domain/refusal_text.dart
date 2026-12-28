import '../../../l10n/generated/app_localizations.dart';

/// Words for the database's own codes for the rules about blocking, the terms
/// of use and daily limits. Null for every other code.
String? refusalText(String? code, AppLocalizations text) => switch (code) {
  'PT403' => text.refusedBlocked,
  'PT428' => text.refusedTerms,
  'PT429' => text.refusedLimit,
  _ => null,
};
