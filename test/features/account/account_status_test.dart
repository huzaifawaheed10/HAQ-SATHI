import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';

void main() {
  Map<String, dynamic> row() => {
    'account_role_text': 'citizen',
    'is_active': true,
    'lawyer_status': 'pending',
    'required_consent_version': 'privacy-safety-v1',
    'has_current_consent': false,
  };

  test('parses the five fields returned by the status RPC', () {
    final status = parseAccountStatus(row());
    expect(status.role, AccountRole.citizen);
    expect(status.isActive, isTrue);
    expect(status.lawyerStatus, LawyerApplicationStatus.pending);
    expect(status.requiredConsentVersion, 'privacy-safety-v1');
    expect(status.hasCurrentConsent, isFalse);
  });

  test(
    'parses all server roles and lawyer statuses including no application',
    () {
      for (final role in AccountRole.values) {
        for (final status in [null, ...LawyerApplicationStatus.values]) {
          final source = row()
            ..['account_role_text'] = role.name
            ..['lawyer_status'] = status?.name;
          final parsed = parseAccountStatus(source);
          expect(parsed.role, role);
          expect(parsed.lawyerStatus, status);
        }
      }
    },
  );

  test('empty, unknown, missing or malformed status fails closed', () {
    expect(() => parseAccountStatus(null), throwsFormatException);
    final badRows = <Map<String, dynamic>>[
      row()..['account_role_text'] = 'owner',
      row()..['lawyer_status'] = 'unknown',
      row()..remove('lawyer_status'),
      row()..['is_active'] = null,
      row()..['has_current_consent'] = 'true',
      row()..['required_consent_version'] = ' ',
      row()..remove('required_consent_version'),
    ];
    for (final bad in badRows) {
      expect(() => parseAccountStatus(bad), throwsFormatException);
    }
  });
}
