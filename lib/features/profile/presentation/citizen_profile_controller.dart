import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../data/supabase_citizen_profile_repository.dart';
import '../domain/citizen_profile.dart';

sealed class CitizenProfileState {
  const CitizenProfileState();
}

final class ProfileLoading extends CitizenProfileState {
  const ProfileLoading();
}

final class ProfileUnavailable extends CitizenProfileState {
  const ProfileUnavailable(this.reason, {this.detailsSaved = false});
  final ProfileFailure reason;
  final bool detailsSaved;
}

enum ProfileSave {
  idle,
  saving,
  saved,
  detailsUnconfirmed,
  contactsUnconfirmed,
  partial,
}

final class ProfileReady extends CitizenProfileState {
  const ProfileReady(this.profile, [this.save = ProfileSave.idle]);
  final CitizenProfile profile;
  final ProfileSave save;

  bool get retryDetails => save == ProfileSave.detailsUnconfirmed;
  bool get retryContacts =>
      save == ProfileSave.contactsUnconfirmed || save == ProfileSave.partial;

  bool canSave(CitizenProfile draft) =>
      save != ProfileSave.saving &&
      (retryDetails ||
          retryContacts ||
          !profile.sameDetails(draft) ||
          !profile.sameContacts(draft));
}

final citizenProfileControllerProvider =
    NotifierProvider.autoDispose<CitizenProfileController, CitizenProfileState>(
      CitizenProfileController.new,
    );

final class CitizenProfileController extends Notifier<CitizenProfileState> {
  @override
  CitizenProfileState build() {
    final owner = citizenProfileOwner(
      ref.watch(accountResolutionProvider),
      ref.watch(authenticationControllerProvider),
    );
    if (owner == null) return const ProfileUnavailable(ProfileFailure.denied);
    unawaited(_load(ref, owner, ref.watch(citizenProfileRepositoryProvider)));
    return const ProfileLoading();
  }

  // Capture the Ref of this build. A refresh, disposal or identity change
  // invalidates it even when a later session belongs to the same citizen.
  bool _current(Ref scope, String owner) =>
      scope.mounted &&
      citizenProfileOwner(
            scope.read(accountResolutionProvider),
            scope.read(authenticationControllerProvider),
          ) ==
          owner;

  Future<void> _load(
    Ref scope,
    String owner,
    CitizenProfileRepository repository,
  ) async {
    try {
      final profile = await Future.sync(() => repository.load(owner));
      if (_current(scope, owner)) state = ProfileReady(profile);
    } catch (error) {
      if (_current(scope, owner)) {
        state = ProfileUnavailable(
          error is ProfileFailure ? error : ProfileFailure.unavailable,
        );
      }
    }
  }

  Future<void> save(ProfileReady original, CitizenProfile draft) async {
    final scope = ref;
    final owner = citizenProfileOwner(
      scope.read(accountResolutionProvider),
      scope.read(authenticationControllerProvider),
    );
    if (owner == null ||
        !identical(state, original) ||
        !original.canSave(draft) ||
        !draft.isValid) {
      return;
    }
    final repository = scope.read(citizenProfileRepositoryProvider);
    var confirmed = original.profile;
    final updateDetails =
        original.retryDetails || !confirmed.sameDetails(draft);
    state = ProfileReady(confirmed, ProfileSave.saving);
    var failure = ProfileSave.detailsUnconfirmed;
    try {
      // Two separate server transactions. Retain the last confirmed values
      // so a retry of a partial save only sends the outstanding changes.
      if (updateDetails) {
        await repository.updateDetails(
          owner,
          displayName: draft.displayName,
          city: draft.city,
        );
        if (!_current(scope, owner)) return;
        confirmed = CitizenProfile(
          displayName: draft.displayName,
          city: draft.city,
          phone: confirmed.phone,
          emergencyPhone: confirmed.emergencyPhone,
          linkedProvider: confirmed.linkedProvider,
        );
      }
      if (original.retryContacts || !confirmed.sameContacts(draft)) {
        failure = updateDetails || original.save == ProfileSave.partial
            ? ProfileSave.partial
            : ProfileSave.contactsUnconfirmed;
        await repository.updateContacts(
          owner,
          phone: draft.phone,
          emergencyPhone: draft.emergencyPhone,
        );
        if (!_current(scope, owner)) return;
      }
      state = ProfileReady(draft, ProfileSave.saved);
    } catch (error) {
      if (!_current(scope, owner)) return;
      state = error == ProfileFailure.denied
          ? ProfileUnavailable(
              ProfileFailure.denied,
              detailsSaved: failure == ProfileSave.partial,
            )
          : ProfileReady(confirmed, failure);
    }
  }
}
