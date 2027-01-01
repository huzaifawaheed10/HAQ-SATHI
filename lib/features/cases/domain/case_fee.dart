import 'package:intl/intl.dart';

/// Where the fee of a case stands, by the server's names.
enum FeeStatus {
  unpaid,
  paid,
  free;

  /// The status the server calls [name], or null for one the app does not
  /// know.
  static FeeStatus? parse(Object? name) => values.asNameMap()[name];
}

/// An amount in Pakistani rupees, which stays on one line. 100 paisa are one
/// rupee.
String rupeesLabel(int paisa) {
  final format = NumberFormat(paisa % 100 == 0 ? '#,##0' : '#,##0.00', 'en');
  return 'Rs.\u00A0${format.format(paisa / 100)}';
}
