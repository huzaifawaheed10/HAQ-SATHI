import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/platform/phone_links.dart';

void main() {
  test('a number is dialled with plain digits, whatever it was typed with', () {
    expect('${callLink('+92 (300) 000-0000')}', 'tel:+923000000000');
    expect('${callLink('۰۳۰۰ ۰۰۰۰۱۲۳')}', 'tel:03000000123');
    expect('${callLink('٠٣٠٠ ٠٠٠٠١٢٣')}', 'tel:03000000123');
  });

  test('WhatsApp gets the number with the code of its country', () {
    for (final number in [
      '0300 0000123',
      '+92 300 0000123',
      '0092-300-0000123',
      '923000000123',
      '3000000123',
      '۰۳۰۰۰۰۰۰۱۲۳',
    ]) {
      expect('${whatsAppLink(number)}', 'https://wa.me/923000000123');
    }
    expect('${whatsAppLink('+44 20 0000 0123')}', 'https://wa.me/442000000123');
  });

  test('a number without a chat gets no link', () {
    for (final number in ['', '+', '15', '1099', '0300', '0' * 20]) {
      expect(whatsAppLink(number), isNull, reason: number);
    }
  });
}
