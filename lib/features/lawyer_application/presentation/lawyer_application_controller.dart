import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../account/domain/account_status.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../profile/presentation/citizen_profile_controller.dart';
import '../data/supabase_lawyer_application_repository.dart';
import '../domain/lawyer_application.dart';

sealed class LawyerApplicationState {
  const LawyerApplicationState();
}

final class ApplicationLoading extends LawyerApplicationState {
  const ApplicationLoading();
}

final class ApplicationError extends LawyerApplicationState {
  const ApplicationError({this.uncertain = false});
  final bool uncertain;
}

final class ApplicationReady extends LawyerApplicationState {
  const ApplicationReady(
    this.application, {
    this.savedName,
    this.submitting = false,
  });
  final LawyerApplication? application;

  /// The name in the profile, for the form. Not read while the application is
  /// pending, because there is no form then.
  final String? savedName;
  final bool submitting;
}

final lawyerApplicationControllerProvider =
    NotifierProvider.autoDispose<
      LawyerApplicationController,
      LawyerApplicationState
    >(LawyerApplicationController.new);

final class LawyerApplicationController
    extends Notifier<LawyerApplicationState> {
  @override
  LawyerApplicationState build() {
    final owner = ref.watch(citizenOwnerProvider);
    final status = ref.watch(
      accountResolutionProvider.select(
        (account) =>
            account is AccountReady ? account.account.lawyerStatus : null,
      ),
    );
    if (owner == null) return const ApplicationError();
    unawaited(
      _load(ref, owner, status, ref.watch(lawyerApplicationRepositoryProvider)),
    );
    return const ApplicationLoading();
  }

  /// Reads the account again and then the application, because the account
  /// says which status the application must have.
  Future<void> reload() async {
    final scope = ref;
    state = const ApplicationLoading();
    await scope
        .read(accountResolutionProvider.notifier)
        .refreshCurrentAccount();
    // A changed account may already have started this over.
    if (scope.mounted) scope.invalidateSelf();
  }

  bool _current(Ref scope, String userId) =>
      scope.mounted &&
      citizenProfileOwner(
            scope.read(accountResolutionProvider),
            scope.read(authenticationControllerProvider),
          ) ==
          userId;

  Future<void> _load(
    Ref scope,
    String owner,
    LawyerApplicationStatus? expected,
    LawyerApplicationRepository repository,
  ) async {
    try {
      final app = await Future.sync(() => repository.load(owner));
      if (!_current(scope, owner)) return;
      final actual = switch (app?.status) {
        null => null,
        ApplicationStatus.pending => LawyerApplicationStatus.pending,
        ApplicationStatus.rejected => LawyerApplicationStatus.rejected,
      };
      if (actual != expected) {
        throw StateError('Account status must be refreshed');
      }
      final name = app?.status == ApplicationStatus.pending
          ? null
          : await repository.savedName(owner);
      if (!_current(scope, owner)) return;
      state = ApplicationReady(app, savedName: name);
    } catch (_) {
      if (_current(scope, owner)) state = const ApplicationError();
    }
  }

  Future<void> submit(
    ApplicationReady original, {
    required String fullName,
    required String license,
    required String council,
  }) async {
    final scope = ref;
    final owner = citizenProfileOwner(
      scope.read(accountResolutionProvider),
      scope.read(authenticationControllerProvider),
    );
    if (owner == null ||
        !identical(state, original) ||
        original.submitting ||
        original.application?.status == ApplicationStatus.pending ||
        !validFullName(fullName) ||
        !validApplicationField(license, 120) ||
        !validApplicationField(council, 160)) {
      return;
    }
    state = ApplicationReady(
      original.application,
      savedName: original.savedName,
      submitting: true,
    );
    try {
      await scope
          .read(lawyerApplicationRepositoryProvider)
          .submit(
            owner,
            fullName: fullName.trim(),
            license: license.trim(),
            barCouncil: council.trim(),
          );
      if (!_current(scope, owner)) return;
      _forgetProfile(scope);
      // A successful RPC alone does not create an applicant-side role grant.
      // The screen stays open and shows the status the server returns.
      await reload();
    } catch (_) {
      // The RPC may have committed even if its reply was lost. Do not allow
      // a repeat submission until both account and application are reloaded.
      if (_current(scope, owner)) {
        _forgetProfile(scope);
        state = const ApplicationError(uncertain: true);
      }
    }
  }

  /// My Profile may be open below the form. With the name from before, its
  /// next save would overwrite the one that was just sent.
  void _forgetProfile(Ref scope) =>
      scope.invalidate(citizenProfileControllerProvider);
}
