import '../../../core/platform/phone_links.dart' show dialled;

/// A mobile number of Pakistan: ten digits that begin with 3, after +92.
final class MobileNumber {
  const MobileNumber._(this._digits);

  final String _digits;

  /// How many digits stand after +92.
  static const length = 10;

  /// The digits of [typed] without the 0 or the code of the country in front.
  static String digitsOf(String typed) =>
      dialled(typed)
          .replaceFirst('+', '')
          .replaceFirst(RegExp(r'^0*(92)?0*'), '');

  /// Null for anything that is no mobile number.
  static MobileNumber? tryParse(String typed) {
    final digits = digitsOf(typed);
    return RegExp(r'^3\d{9}$').hasMatch(digits) ? MobileNumber._(digits) : null;
  }

  String get international => '+92$_digits';

  @override
  bool operator ==(Object other) =>
      other is MobileNumber && other._digits == _digits;

  @override
  int get hashCode => _digits.hashCode;
}
