import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/domain/mobile_number.dart';
import 'package:haqsathi/features/auth/presentation/mobile_number_field.dart';

void main() {
  group('a mobile number', () {
    for (final typed in [
      '3001234567',
      '300 1234567',
      '0300 1234567',
      '0300-1234567',
      '+92 300 1234567',
      '923001234567',
      '0092 300 1234567',
      '+92 0300 1234567',
      '۰۳۰۰ ۱۲۳۴۵۶۷',
      '٠٣٠٠١٢٣٤٥٦٧',
    ]) {
      test('is understood when it is typed as $typed', () {
        expect(MobileNumber.tryParse(typed)?.international, '+923001234567');
      });
    }

    for (final typed in [
      '',
      '300 123456',
      '300 12345678',
      '042 1234567',
      '2001234567',
      'my number',
    ]) {
      test('is not "$typed"', () {
        expect(MobileNumber.tryParse(typed), isNull);
      });
    }

    test('is the same number however it was typed', () {
      expect(
        MobileNumber.tryParse('0300 1234567'),
        MobileNumber.tryParse('+92 300 1234567'),
      );
      expect(
        MobileNumber.tryParse('300 1234567'),
        isNot(MobileNumber.tryParse('300 1234568')),
      );
    });
  });

  group('while it is typed', () {
    TextEditingValue typed(String text, [int? cursor]) =>
        MobileNumberFormatter().formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: cursor ?? text.length),
          ),
        );

    test('it stands in two groups, without the 0 and the code in front', () {
      expect(typed('300').text, '300');
      expect(typed('3001').text, '300 1');
      expect(typed('03001234567').text, '300 1234567');
      expect(typed('+92 300-1234567').text, '300 1234567');
      expect(typed('۰۳۰۰۱۲').text, '300 12');
    });

    test('it ends after ten digits', () {
      expect(typed('300123456789').text, '300 1234567');
    });

    test('the cursor stays behind the digit that was typed', () {
      expect(typed('0300').selection.baseOffset, 3);
      expect(typed('3001').selection.baseOffset, 5);
      // In the middle: 3|00 1234567.
      expect(typed('300 1234567', 1).selection.baseOffset, 1);
      expect(typed('300 1234567', 6).selection.baseOffset, 6);
      expect(typed('300123456789').selection.baseOffset, 11);
    });
  });
}
