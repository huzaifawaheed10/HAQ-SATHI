import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';

void main() {
  test('trims optional fields and maps deliberate clears to null', () {
    final edited = const CitizenProfile().edited(
      displayName: '  ٹیسٹ  ',
      city: '  ',
      phone: '',
      emergencyPhone: '  +92 000 000  ',
    );
    expect(edited.displayName, 'ٹیسٹ');
    expect(edited.city, isNull);
    expect(edited.phone, isNull);
    expect(edited.emergencyPhone, '+92 000 000');
    expect(edited.isValid, isTrue);
  });

  test(
    'text fields follow PostgreSQL character limits and reject controls',
    () {
      expect(CitizenProfile.validText(null), isTrue);
      expect(CitizenProfile.validText('𐐀' * 120), isTrue);
      expect(CitizenProfile.validText('ش' * 121), isFalse);
      expect(CitizenProfile.validText('a\nb'), isFalse);
      expect(CitizenProfile.validText('a\x00b'), isFalse);
    },
  );

  test('both phones accept formatted local and international numbers', () {
    for (final value in [
      null,
      '',
      '+92 (000) 111-222',
      '۱۲۳',
      '١٢٣',
      '0' * 32,
    ]) {
      expect(CitizenProfile.validPhone(value), isTrue);
    }
    for (final value in ['--', '+ 12', '12+34', '123x', '0' * 33]) {
      expect(CitizenProfile.validPhone(value), isFalse);
    }
  });

  test('a name is short where there is little room', () {
    String? short(String? name) => CitizenProfile(displayName: name).shortName;
    expect(short('Synthetic Khan'), 'Synthetic K.');
    expect(short(' synthetic  middle khan '), 'synthetic K.');
    expect(short('Synthetic'), 'Synthetic');
    expect(short('عائشہ خان'), 'عائشہ');
    expect(short('  '), isNull);
    expect(short(null), isNull);
  });
}
