import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/presentation/authentication_failure_message.dart';
import 'package:haqsathi/l10n/generated/app_localizations_en.dart';
import 'package:haqsathi/l10n/generated/app_localizations_ur.dart';

void main() {
  test('every failure has a nonempty English and Urdu message', () {
    for (final failure in AuthenticationFailureKind.values) {
      expect(
        authenticationFailureMessage(failure, AppLocalizationsEn()),
        isNotEmpty,
      );
      expect(
        authenticationFailureMessage(failure, AppLocalizationsUr()),
        isNotEmpty,
      );
    }
  });
}
