import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/request_limit.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/authentication_failure.dart';
import '../domain/mobile_number.dart';
import '../domain/phone_sign_in.dart';
import 'supabase_authentication_repository.dart';

final phoneSignInRepositoryProvider = Provider<PhoneSignInRepository>(
  (ref) => SupabasePhoneSignInRepository(ref.watch(supabaseClientProvider)),
);

final class SupabasePhoneSignInRepository implements PhoneSignInRepository {
  const SupabasePhoneSignInRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<void> sendCode(MobileNumber number) => _ask(
    () => _client.auth.signInWithOtp(phone: number.international),
    // The server refuses the number, or it has nobody who sends its messages.
    refused: AuthenticationFailureKind.smsNotSent,
  );

  /// An answer that comes after the time limit still signs in.
  @override
  Future<void> signIn(MobileNumber number, String code) => _ask(
    () => _client.auth.verifyOTP(
      phone: number.international,
      token: code,
      type: OtpType.sms,
    ),
    refused: AuthenticationFailureKind.wrongCode,
  );

  Future<void> _ask(
    Future<void> Function() ask, {
    required AuthenticationFailureKind refused,
  }) async {
    try {
      await ask().timeout(requestLimit);
    } on AuthException catch (error) {
      throw error.code == 'validation_failed'
          ? AuthenticationFailure(refused)
          : mapSupabaseAuthenticationFailure(error);
    } catch (error) {
      throw mapSupabaseAuthenticationFailure(error);
    }
  }
}
