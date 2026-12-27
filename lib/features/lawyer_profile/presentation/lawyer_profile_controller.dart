import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../data/supabase_lawyer_profile_repository.dart';
import '../domain/lawyer_profile.dart';

sealed class LawyerProfileState {
  const LawyerProfileState();
}

final class LawyerProfileLoading extends LawyerProfileState {
  const LawyerProfileLoading();
}

final class LawyerProfileError extends LawyerProfileState {
  const LawyerProfileError();
}

final class LawyerProfileReady extends LawyerProfileState {
  const LawyerProfileReady(this.profile, {this.busy = false, this.message});
  final LawyerProfile profile;
  final bool busy;
  final LawyerProfileMessage? message;
}

enum LawyerProfileMessage {
  saved,

  /// The server does not hold everything that was sent.
  notSaved,
  pinNotChanged,

  /// What the server holds could not be read, so it has to be checked.
  unconfirmed,
}

final lawyerProfileControllerProvider =
    NotifierProvider.autoDispose<LawyerProfileController, LawyerProfileState>(
      LawyerProfileController.new,
    );

final class LawyerProfileController extends Notifier<LawyerProfileState> {
  /// Whether a profile holds what was last sent, and what to say if not.
  ({bool Function(LawyerProfile profile) isHeld, LawyerProfileMessage ifNot})?
  _sent;

  @override
  LawyerProfileState build() {
    final owner = ref.watch(lawyerOwnerProvider);
    if (owner == null) return const LawyerProfileError();
    unawaited(_load(ref, owner));
    return const LawyerProfileLoading();
  }

  bool _current(Ref scope, String owner) =>
      scope.mounted &&
      lawyerProfileOwner(
            scope.read(accountResolutionProvider),
            scope.read(authenticationControllerProvider),
          ) ==
          owner;

  Future<void> _load(Ref scope, String owner) async {
    // Starts once build has returned Loading. A failure that comes at once,
    // such as a repository that cannot be made, would otherwise be set
    // during build and then replaced by Loading, which never ends; the
    // Requests list waits for this state, so it would never show.
    await Future<void>.value();
    try {
      final profile = await scope
          .read(lawyerProfileRepositoryProvider)
          .load(owner);
      if (_current(scope, owner)) state = LawyerProfileReady(profile);
    } catch (_) {
      if (_current(scope, owner)) state = const LawyerProfileError();
    }
  }

  Future<void> save(
    LawyerProfileReady original, {
    required String? city,
    required String? bio,
    required String? officeAddress,
    required String? officeHours,
    required String? education,
    required String? caseHighlights,
    required List<String> languages,
    required List<String> courts,
    required List<int> practiceAreaIds,
    required int years,
    required int feePaisa,
    required bool available,
    required bool proBono,
    required String? phone,
    required String? emergencyPhone,
  }) async {
    final scope = ref;
    final owner = lawyerProfileOwner(
      scope.read(accountResolutionProvider),
      scope.read(authenticationControllerProvider),
    );
    if (owner == null || !identical(state, original) || original.busy) return;
    state = LawyerProfileReady(original.profile, busy: true);
    _sent = (
      ifNot: LawyerProfileMessage.notSaved,
      isHeld: (profile) =>
          profile.city == city &&
          profile.bio == bio &&
          profile.officeAddress == officeAddress &&
          profile.officeHours == officeHours &&
          profile.education == education &&
          profile.caseHighlights == caseHighlights &&
          profile.experienceYears == years &&
          profile.consultationFeePaisa == feePaisa &&
          profile.available == available &&
          profile.acceptsProBono == proBono &&
          profile.phone == phone &&
          profile.emergencyPhone == emergencyPhone &&
          setEquals(profile.languages.toSet(), languages.toSet()) &&
          setEquals(profile.courts.toSet(), courts.toSet()) &&
          setEquals(profile.practiceAreaIds.toSet(), practiceAreaIds.toSet()),
    );
    final repo = scope.read(lawyerProfileRepositoryProvider);
    var confirmed = false;
    try {
      await repo.updateProfile(
        owner,
        city: city,
        bio: bio,
        officeAddress: officeAddress,
        officeHours: officeHours,
        experienceYears: years,
        consultationFeePaisa: feePaisa,
        available: available,
        acceptsProBono: proBono,
        education: education,
        caseHighlights: caseHighlights,
      );
      if (!_current(scope, owner)) return;
      await repo.updateRelationships(
        owner,
        original: original.profile,
        languages: languages,
        courts: courts,
        practiceAreaIds: practiceAreaIds,
      );
      if (!_current(scope, owner)) return;
      final changedPhone = phone != original.profile.phone;
      final changedEmergency =
          emergencyPhone != original.profile.emergencyPhone;
      if (changedPhone || changedEmergency) {
        final current = await repo.load(owner);
        if (!_current(scope, owner)) return;
        await repo.updateContacts(
          owner,
          phone: changedPhone ? phone : current.phone,
          emergencyPhone: changedEmergency
              ? emergencyPhone
              : current.emergencyPhone,
        );
      }
      confirmed = true;
    } catch (_) {
      // Each step is saved on its own, so what arrived is read below.
    }
    await _read(scope, owner, original.profile, confirmed: confirmed);
  }

  /// The two switches on Requests. Everything else stays as it is saved.
  Future<void> setSwitches(
    LawyerProfileReady original, {
    bool? available,
    bool? proBono,
  }) {
    final saved = original.profile;
    return save(
      original,
      city: saved.city,
      bio: saved.bio,
      officeAddress: saved.officeAddress,
      officeHours: saved.officeHours,
      education: saved.education,
      caseHighlights: saved.caseHighlights,
      languages: saved.languages,
      courts: saved.courts,
      practiceAreaIds: saved.practiceAreaIds,
      years: saved.experienceYears,
      feePaisa: saved.consultationFeePaisa,
      available: available ?? saved.available,
      proBono: proBono ?? saved.acceptsProBono,
      phone: saved.phone,
      emergencyPhone: saved.emergencyPhone,
    );
  }

  /// Reads what the server holds after a change. The next save needs it, and
  /// after a change without a clear answer it tells what arrived. The form
  /// stays on the screen, so what was typed is kept.
  Future<void> _read(
    Ref scope,
    String owner,
    LawyerProfile shown, {
    required bool confirmed,
  }) async {
    if (!_current(scope, owner)) return;
    final sent = _sent!;
    try {
      final profile = await scope
          .read(lawyerProfileRepositoryProvider)
          .load(owner);
      if (!_current(scope, owner)) return;
      state = LawyerProfileReady(
        profile,
        message: confirmed || sent.isHeld(profile)
            ? LawyerProfileMessage.saved
            : sent.ifNot,
      );
    } catch (_) {
      if (_current(scope, owner)) {
        state = LawyerProfileReady(
          shown,
          message: LawyerProfileMessage.unconfirmed,
        );
      }
    }
  }

  /// Checks a change that could not be confirmed.
  Future<void> checkAgain(LawyerProfileReady shown) async {
    final scope = ref;
    final owner = lawyerProfileOwner(
      scope.read(accountResolutionProvider),
      scope.read(authenticationControllerProvider),
    );
    if (owner == null || !identical(state, shown) || _sent == null) return;
    state = LawyerProfileReady(shown.profile, busy: true);
    await _read(scope, owner, shown.profile, confirmed: false);
  }

  Future<void> setPin(
    LawyerProfileReady original, {
    required bool share,
    double? latitude,
    double? longitude,
  }) async {
    final scope = ref;
    final owner = lawyerProfileOwner(
      scope.read(accountResolutionProvider),
      scope.read(authenticationControllerProvider),
    );
    if (owner == null || !identical(state, original) || original.busy) return;
    state = LawyerProfileReady(original.profile, busy: true);
    _sent = (
      ifNot: LawyerProfileMessage.pinNotChanged,
      isHeld: (profile) =>
          profile.officePinSharedAt != original.profile.officePinSharedAt,
    );
    var confirmed = false;
    try {
      await scope
          .read(lawyerProfileRepositoryProvider)
          .setOfficePin(
            owner,
            share: share,
            latitude: latitude,
            longitude: longitude,
          );
      confirmed = true;
    } catch (_) {
      // Whether it arrived is read below.
    }
    await _read(scope, owner, original.profile, confirmed: confirmed);
  }
}
