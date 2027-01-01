import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import 'bidi_isolate.dart';

/// The day of [time] as people say it, "Today" or "12 Dec", and its hour. AM
/// and PM never go to the next line without it.
({String day, String hour}) dayAndHour(
  DateTime time,
  AppLocalizations text, {
  DateTime? now,
}) {
  final at = time.toLocal();
  final today = now ?? DateTime.now();
  final days = DateTime.utc(
    at.year,
    at.month,
    at.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  // In Urdu, the isolate keeps an English date in one piece.
  String latin(String words) =>
      text.localeName == 'ur' ? isolated(words) : words;
  return (
    day: switch (days) {
      0 => text.dayToday,
      1 => text.dayTomorrow,
      -1 => text.dayYesterday,
      _ => latin(
        DateFormat(at.year == today.year ? 'd MMM' : 'd MMM yyyy').format(at),
      ),
    },
    hour: latin(DateFormat('h:mm\u00A0a').format(at)),
  );
}
