import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/supabase/server_refusal.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('a database or PostgREST code is a refusal', () {
    for (final code in const ['42501', '22023', '55000', '28000', 'PGRST202']) {
      expect(
        serverRefused(PostgrestException(message: 'Synthetic', code: code)),
        isTrue,
        reason: code,
      );
    }
  });

  test('an HTTP status or no code leaves the outcome unknown', () {
    for (final code in const ['502', '504', '200', '', null]) {
      expect(
        serverRefused(PostgrestException(message: 'Synthetic', code: code)),
        isFalse,
        reason: '$code',
      );
    }
  });
}
