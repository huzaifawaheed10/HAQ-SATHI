import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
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

enum LawyerProfileMessage { saved, unconfirmed }

final lawyerProfileControllerProvider =
    NotifierProvider.autoDispose<LawyerProfileController, LawyerProfileState>(
      LawyerProfileController.new,
    );

final class LawyerProfileController extends Notifier<LawyerProfileState> {
  @override
  LawyerProfileState build() {
    final auth = ref.watch(authenticationControllerProvider);
    final owner = ref.watch(
      accountResolutionProvider.select(
        (account) => lawyerProfileOwner(account, auth),
      ),
    );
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
    final repo = scope.read(lawyerProfileRepositoryProvider);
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
      if (!_current(scope, owner)) return;
      final result = await repo.load(owner);
      if (_current(scope, owner)) {
        state = LawyerProfileReady(result, message: LawyerProfileMessage.saved);
      }
    } catch (_) {
      if (_current(scope, owner)) {
        state = LawyerProfileReady(
          original.profile,
          message: LawyerProfileMessage.unconfirmed,
        );
      }
    }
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
    try {
      final repo = scope.read(lawyerProfileRepositoryProvider);
      await repo.setOfficePin(
        owner,
        share: share,
        latitude: latitude,
        longitude: longitude,
      );
      if (!_current(scope, owner)) return;
      final profile = await repo.load(owner);
      if (_current(scope, owner)) {
        state = LawyerProfileReady(
          profile,
          message: LawyerProfileMessage.saved,
        );
      }
    } catch (_) {
      if (_current(scope, owner)) {
        state = LawyerProfileReady(
          original.profile,
          message: LawyerProfileMessage.unconfirmed,
        );
      }
    }
  }
}
