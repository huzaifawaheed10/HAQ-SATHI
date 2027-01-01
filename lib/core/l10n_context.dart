import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../l10n/generated/app_localizations.dart';
import 'errors/app_exception.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  bool get isUrdu => Localizations.localeOf(this).languageCode == 'ur';

  String date(DateTime value) =>
      DateFormat('d MMM yyyy', l10n.localeName).format(value.toLocal());

  String dateTime(DateTime value) => DateFormat(
    'd MMM yyyy · h:mm a',
    l10n.localeName,
  ).format(value.toLocal());

  /// Amounts are integer paisa; rupees are shown without decimals when whole.
  String rupees(int paisa) => l10n.rupees(formatRupees(paisa));

  String errorText(Object error) {
    final kind = error is AppException ? error.kind : AppErrorKind.unknown;
    return switch (kind) {
      AppErrorKind.offline => l10n.errorOffline,
      AppErrorKind.permission => l10n.errorPermission,
      AppErrorKind.invalid => l10n.errorInvalid,
      AppErrorKind.conflict => l10n.errorConflict,
      AppErrorKind.rateLimited => l10n.errorRateLimited,
      AppErrorKind.invalidCredentials => l10n.errorCredentials,
      AppErrorKind.emailNotConfirmed => l10n.errorEmailNotConfirmed,
      AppErrorKind.emailTaken => l10n.errorEmailTaken,
      AppErrorKind.weakPassword => l10n.errorWeakPassword,
      AppErrorKind.unknown => l10n.errorUnknown,
    };
  }
}

String formatRupees(int paisa) => NumberFormat(
  paisa % 100 == 0 ? '#,##0' : '#,##0.00',
  'en',
).format(paisa / 100);

/// Parses typed rupees to paisa; null when it is not a valid amount.
int? parseRupees(String input) {
  final text = input.replaceAll(',', '').trim();
  if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(text)) return null;
  final parts = text.split('.');
  final paisa = parts.length == 2 ? parts[1].padRight(2, '0') : '00';
  return int.parse(parts[0]) * 100 + int.parse(paisa);
}
