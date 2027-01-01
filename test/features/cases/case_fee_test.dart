import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/cases/domain/case_fee.dart';

void main() {
  test('an amount is shown in rupees, with its paisa only when it has any', () {
    expect(rupeesLabel(0), 'Rs.\u00A00');
    expect(rupeesLabel(4500000), 'Rs.\u00A045,000');
    expect(rupeesLabel(125050), 'Rs.\u00A01,250.50');
  });

  test('only the names the server uses are a fee status', () {
    for (final status in FeeStatus.values) {
      expect(FeeStatus.parse(status.name), status);
    }
    expect(FeeStatus.parse('refunded'), isNull);
    expect(FeeStatus.parse(null), isNull);
  });
}
