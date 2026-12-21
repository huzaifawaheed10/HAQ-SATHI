import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/profile/presentation/citizen_profile_controller.dart';

import '../../support/profile_fakes.dart';

void main() {
  late FakeProfiles profiles;
  late FakeCitizenSession auth;
  late ProviderContainer container;
  final provider = citizenProfileControllerProvider;
  const draft = CitizenProfile(
    displayName: 'Updated',
    city: 'New city',
    phone: '555',
  );
  CitizenProfileController controller() => container.read(provider.notifier);
  ProfileReady ready() => container.read(provider) as ProfileReady;
  Future<void> settle() async {
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() {
    auth = FakeCitizenSession();
    profiles = FakeProfiles();
    container = auth.container(profiles);
    container.listen(provider, (_, _) {});
  });
  tearDown(() => auth.events.close());

  test(
    'the profile path requires a matching identity and trusted citizen status',
    () {
      const signedIn = AuthenticationAuthenticated(
        AuthenticationIdentity('first'),
      );
      const mismatched = AccountReady('second', eligibleCitizen);
      expect(
        entryRedirect(citizenProfilePath, mismatched, signedIn),
        '/account',
      );
      expect(
        entryRedirect(
          citizenProfilePath,
          const AccountSignedOut(),
          const AuthenticationUnauthenticated(),
        ),
        '/auth',
      );
      expect(
        entryRedirect(citizenProfilePath, const AccountLoading(), signedIn),
        '/account',
      );
      for (final status in [null, ...LawyerApplicationStatus.values]) {
        final resolved = AccountReady(
          'first',
          AccountStatus(
            role: AccountRole.citizen,
            isActive: true,
            lawyerStatus: status,
            hasCurrentConsent: true,
            requiredConsentVersion: reviewedDevelopmentConsentVersion,
          ),
        );
        final allowed =
            status == null ||
            status == LawyerApplicationStatus.pending ||
            status == LawyerApplicationStatus.rejected;
        expect(
          entryRedirect(citizenProfilePath, resolved, signedIn),
          allowed ? null : '/account',
        );
      }
    },
  );

  test('never calls repository for an account with expired consent', () async {
    auth.status = const AccountStatus(
      role: AccountRole.citizen,
      isActive: true,
      lawyerStatus: null,
      requiredConsentVersion: reviewedDevelopmentConsentVersion,
      hasCurrentConsent: false,
    );
    await settle();
    expect(container.read(provider), isA<ProfileUnavailable>());
    expect(profiles.loads, isEmpty);
  });

  test(
    'rejects invalid drafts, stale submit callbacks and unchanged saves',
    () async {
      await settle();
      final original = ready();
      await controller().save(original, original.profile);
      await controller().save(
        original,
        const CitizenProfile(emergencyPhone: 'x'),
      );
      await controller().save(ProfileReady(original.profile), draft);
      expect(profiles.contacts, isEmpty);
      expect(profiles.details, isEmpty);
      await controller().save(original, draft);
      await controller().save(original, const CitizenProfile());
      expect(profiles.details, [
        (id: 'first', name: 'Updated', city: 'New city'),
      ]);
      expect(profiles.contacts, [(id: 'first', phone: '555', emergency: null)]);
      expect(ready().save, ProfileSave.saved);
    },
  );

  test(
    'blocks duplicate saves and retries only the unconfirmed contact RPC',
    () async {
      await settle();
      final original = ready();
      profiles.pendingDetails = Completer<void>();
      profiles.contactsError = ProfileFailure.offline;
      final pending = controller().save(original, draft);
      expect(ready().save, ProfileSave.saving);
      await controller().save(original, draft);
      await controller().save(ready(), draft);
      expect(profiles.details, hasLength(1));
      expect(profiles.contacts, isEmpty);
      profiles.pendingDetails!.complete();
      await pending;
      expect(ready().save, ProfileSave.partial);
      expect(ready().profile.displayName, draft.displayName);
      expect(ready().profile.phone, profiles.first.phone);
      profiles.contactsError = null;
      await controller().save(ready(), draft);
      expect(profiles.details, hasLength(1));
      expect(profiles.contacts, hasLength(2));
      expect(ready().save, ProfileSave.saved);
    },
  );

  test('an unconfirmed details update stops before contact changes', () async {
    await settle();
    profiles.detailsError = Exception('private detail');
    await controller().save(ready(), draft);
    expect(profiles.contacts, isEmpty);
    expect(ready().save, ProfileSave.detailsUnconfirmed);
    profiles.detailsError = null;
    await controller().save(ready(), draft);
    expect(ready().save, ProfileSave.saved);
    expect(profiles.contacts, hasLength(1));
  });

  test('a switch during a load drops the previous account response', () async {
    profiles.pendingLoad = Completer<CitizenProfile>();
    await settle();
    expect(container.read(provider), isA<ProfileLoading>());
    auth.switchTo('second');
    await settle();
    profiles.pendingLoad!.complete(profiles.first);
    await settle();
    expect(ready().profile.displayName, 'Second');
    expect(ready().profile.phone, isNull);
  });

  test(
    'an account switch between saves never submits the first user’s contacts',
    () async {
      await settle();
      final original = ready();
      profiles.pendingDetails = Completer<void>();
      final pending = controller().save(original, draft);
      auth.switchTo('second');
      await settle();
      profiles.pendingDetails!.complete();
      await pending;
      await controller().save(original, draft);
      expect(profiles.details.single.id, 'first');
      expect(profiles.contacts, isEmpty);
      expect(ready().profile.displayName, 'Second');
    },
  );

  test(
    'sign-out discards in-flight contact changes even on a late completion',
    () async {
      await settle();
      profiles.pendingContacts = Completer<void>();
      final pending = controller().save(ready(), draft);
      await settle();
      expect(profiles.contacts, hasLength(1));
      await auth.signOut();
      profiles.pendingContacts!.complete();
      await pending;
      await settle();
      expect(container.read(provider), isA<ProfileUnavailable>());
    },
  );

  test('access denial removes the private snapshot', () async {
    await settle();
    profiles.contactsError = ProfileFailure.denied;
    await controller().save(ready(), draft);
    expect(
      (container.read(provider) as ProfileUnavailable).reason,
      ProfileFailure.denied,
    );
  });
}
