/// [phone] without spaces and signs, and with plain digits: it may have been
/// typed with Urdu ones. A + stays in front.
String dialled(String phone) {
  final digits = StringBuffer();
  for (final rune in phone.runes) {
    final digit = switch (rune) {
      >= 0x30 && <= 0x39 => rune - 0x30,
      >= 0x660 && <= 0x669 => rune - 0x660,
      >= 0x6F0 && <= 0x6F9 => rune - 0x6F0,
      _ => null,
    };
    if (digit != null) {
      digits.write(digit);
    } else if (rune == 0x2B && digits.isEmpty) {
      digits.write('+');
    }
  }
  return '$digits';
}

/// Opens the phone app with the number. The call starts only there.
Uri callLink(String phone) => Uri(scheme: 'tel', path: dialled(phone));

/// The WhatsApp chat with [phone], or null for a number that has none, such as
/// 15. A number without the code of a country is one of Pakistan.
Uri? whatsAppLink(String phone) {
  final number = dialled(phone);
  final international = number.startsWith('+')
      ? number.substring(1)
      : number.startsWith('00')
      ? number.substring(2)
      : number.startsWith('0')
      ? '92${number.substring(1)}'
      : number.length == 10 && number.startsWith('3')
      ? '92$number'
      : number;
  return RegExp(r'^[1-9][0-9]{9,14}$').hasMatch(international)
      ? Uri.https('wa.me', '/$international')
      : null;
}
