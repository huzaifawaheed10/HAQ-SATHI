import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';

import 'fake_oauth_attempt_store.dart';

const eligibleCitizen = AccountStatus(
  role: AccountRole.citizen,
  isActive: true,
  lawyerStatus: null,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

class FakeCitizenSession
    implements AuthenticationRepository, AccountStatusRepository {
  final events = StreamController<AuthenticationEvent>.broadcast(sync: true);
  AccountStatus status = eligibleCitizen;
  int signOuts = 0;
  int statusReads = 0;

  /// How long an account status read takes. A real read crosses the network,
  /// so the app shows its loading state for frames; zero answers at once.
  Duration statusDelay = Duration.zero;

  ProviderContainer container(
    FakeProfiles profiles, [
    List<Override> more = const [],
  ]) => ProviderContainer.test(
    overrides: [
      ...more,
      authenticationRepositoryProvider.overrideWithValue(this),
      accountStatusRepositoryProvider.overrideWithValue(this),
      oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
      citizenProfileRepositoryProvider.overrideWithValue(profiles),
    ],
  );

  @override
  Stream<AuthenticationEvent> get changes => events.stream;

  /// What renewing the session answers, when it fails.
  Object? restoreError;
  Duration restoreDelay = Duration.zero;

  /// False for a phone that nobody is signed in on.
  bool signedIn = true;

  @override
  Future<AuthenticationIdentity?> restoreSession() async {
    if (restoreDelay > Duration.zero) await Future<void>.delayed(restoreDelay);
    if (restoreError case final error?) throw error;
    return signedIn ? const AuthenticationIdentity('first') : null;
  }

  /// The SDK renewed the token of the signed-in user, as it does each hour.
  void renewToken({DateTime? expiresAt}) => events.add(
    AuthenticationEvent.authenticated(
      AuthenticationIdentity('first', expiresAt: expiresAt),
      isSignIn: false,
    ),
  );

  void switchTo(String userId) {
    events.add(
      AuthenticationEvent.authenticated(AuthenticationIdentity(userId)),
    );
  }

  /// What the account check answers, when it fails.
  Object? statusError;

  @override
  Future<AccountStatus> getMyAccountStatus() async {
    statusReads++;
    if (statusDelay > Duration.zero) await Future<void>.delayed(statusDelay);
    if (statusError case final error?) throw error;
    return status;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    events.add(const AuthenticationEvent.signedOut());
  }

  @override
  Future<void> startSignIn(AuthenticationProvider provider) =>
      throw StateError('Profile tests must never start OAuth');
}

class FakeProfiles implements CitizenProfileRepository {
  final loads = <String>[];
  final details = <({String id, String? name, String? city})>[];
  final contacts = <({String id, String? phone, String? emergency})>[];
  Completer<CitizenProfile>? pendingLoad;
  Completer<void>? pendingDetails;
  Completer<void>? pendingContacts;
  Object? loadError;
  Object? detailsError;
  Object? contactsError;
  CitizenProfile first = const CitizenProfile(
    displayName: 'Test Citizen',
    city: 'City One',
    phone: '000-111',
    emergencyPhone: '000-222',
    linkedProvider: AuthenticationProvider.google,
  );

  @override
  Future<CitizenProfile> load(String userId) async {
    loads.add(userId);
    if (loadError case final error?) throw error;
    if (userId == 'second') return const CitizenProfile(displayName: 'Second');
    return pendingLoad == null ? first : await pendingLoad!.future;
  }

  @override
  Future<void> updateDetails(
    String userId, {
    required String? displayName,
    required String? city,
  }) async {
    details.add((id: userId, name: displayName, city: city));
    if (detailsError case final error?) throw error;
    await pendingDetails?.future;
  }

  @override
  Future<void> updateContacts(
    String userId, {
    required String? phone,
    required String? emergencyPhone,
  }) async {
    contacts.add((id: userId, phone: phone, emergency: emergencyPhone));
    if (contactsError case final error?) throw error;
    await pendingContacts?.future;
  }
}
