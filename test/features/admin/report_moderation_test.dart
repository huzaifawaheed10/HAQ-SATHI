import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';

void main() {
  group('isValidResolutionReason', () {
    test('an empty or blank reason is rejected', () {
      expect(isValidResolutionReason(''), isFalse);
      expect(isValidResolutionReason('   '), isFalse);
    });

    test('one character is the shortest valid reason', () {
      expect(isValidResolutionReason('a'), isTrue);
    });

    test('the reason is trimmed before the length is checked', () {
      expect(isValidResolutionReason('  checked  '), isTrue);
    });

    test('1000 characters is valid and 1001 is not', () {
      expect(
        isValidResolutionReason('x' * reportResolutionReasonMaxLength),
        isTrue,
      );
      expect(
        isValidResolutionReason('x' * (reportResolutionReasonMaxLength + 1)),
        isFalse,
      );
    });

    test('characters are counted, not bytes', () {
      // Urdu letters take more bytes than one character each.
      expect(isValidResolutionReason('ا' * 1000), isTrue);
    });
  });
}
