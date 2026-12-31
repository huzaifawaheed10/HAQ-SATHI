import 'dart:math' as math;

import 'package:flutter/services.dart';

import '../domain/mobile_number.dart';

/// Shows a number as 300 1234567 while it is typed or pasted.
final class MobileNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = _first(MobileNumber.digitsOf(newValue.text));
    final cursor = newValue.selection.isValid
        ? newValue.selection.extentOffset
        : newValue.text.length;
    // As many digits stand before the cursor as before.
    final before = _first(
      MobileNumber.digitsOf(newValue.text.substring(0, cursor)),
    ).length;
    return TextEditingValue(
      text: digits.length > 3
          ? '${digits.substring(0, 3)} ${digits.substring(3)}'
          : digits,
      selection: TextSelection.collapsed(
        offset: before > 3 ? before + 1 : before,
      ),
    );
  }

  static String _first(String digits) =>
      digits.substring(0, math.min(digits.length, MobileNumber.length));
}
