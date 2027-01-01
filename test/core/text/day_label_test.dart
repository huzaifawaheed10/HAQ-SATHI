import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/core/text/day_label.dart';
import 'package:haqsathi/l10n/generated/app_localizations_en.dart';
import 'package:haqsathi/l10n/generated/app_localizations_ur.dart';

void main() {
  final now = DateTime(2026, 12, 31, 23, 30);
  test('the days around today have a name', () {
    String say(DateTime time) {
      final (:day, :hour) = dayAndHour(time, AppLocalizationsEn(), now: now);
      return '$day · $hour';
    }

    expect(say(DateTime(2026, 12, 31, 10, 15)), 'Today · 10:15\u00A0AM');
    expect(say(DateTime(2027, 1, 1, 0, 5)), 'Tomorrow · 12:05\u00A0AM');
    expect(say(DateTime(2026, 12, 30, 23)), 'Yesterday · 11:00\u00A0PM');
    expect(say(DateTime(2026, 12, 12, 14)), '12 Dec · 2:00\u00A0PM');
    expect(say(DateTime(2027, 1, 2, 9)), '2 Jan 2027 · 9:00\u00A0AM');
  });

  test('in Urdu the English parts stay in one piece', () {
    final (:day, :hour) = dayAndHour(
      DateTime(2026, 12, 12, 14),
      AppLocalizationsUr(),
      now: now,
    );
    expect((day, hour), (isolated('12 Dec'), isolated('2:00\u00A0PM')));
  });
}
