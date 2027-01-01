import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:haqsathi/features/auth/data/supabase_phone_sign_in_repository.dart';
import 'package:haqsathi/features/auth/data/supabase_sign_in_ways_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/mobile_number.dart';
import 'package:haqsathi/features/auth/domain/phone_sign_in.dart';

/// The sign-in server as far as phone numbers go. No SMS is sent.
final class FakePhoneSignIn implements PhoneSignInRepository {
  final sent = <MobileNumber>[];
  final tried = <(MobileNumber, String)>[];
  AuthenticationFailureKind? sendFails;
  AuthenticationFailureKind? signInFails;

  /// Set to keep the answers back.
  Completer<void>? answer;

  /// Tells the app that somebody signed in.
  void Function()? onSignedIn;

  @override
  Future<void> sendCode(MobileNumber number) async {
    sent.add(number);
    await answer?.future;
    if (sendFails case final kind?) throw AuthenticationFailure(kind);
  }

  @override
  Future<void> signIn(MobileNumber number, String code) async {
    tried.add((number, code));
    await answer?.future;
    if (signInFails case final kind?) throw AuthenticationFailure(kind);
    onSignedIn?.call();
  }

  /// With the [ways] that are switched on. Null: the server does not say.
  List<Override> overrides({Set<AuthenticationProvider>? ways}) => [
    phoneSignInRepositoryProvider.overrideWithValue(this),
    signInWaysRepositoryProvider.overrideWithValue(FakeSignInWays(ways)),
  ];
}

/// The ways on the page that has no email address.
const waysWithPhone = {
  AuthenticationProvider.google,
  AuthenticationProvider.facebook,
  AuthenticationProvider.phone,
};

final class FakeSignInWays implements SignInWaysRepository {
  FakeSignInWays(this.ways);
  final Set<AuthenticationProvider>? ways;

  @override
  Future<Set<AuthenticationProvider>> switchedOn() async =>
      ways ??
      (throw const AuthenticationFailure(AuthenticationFailureKind.network));
}
