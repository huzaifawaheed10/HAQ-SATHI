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
    this.applicant,
    this.submitting = false,
    this.photoFailed = false,
  });
  final LawyerApplication? application;

  /// What the form starts with. Not read while the application is pending,
  /// because there is no form then.
  final Applicant? applicant;
  final bool submitting;

  /// Nothing was sent, because the photo did not arrive.
  final bool photoFailed;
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
      final applicant = app?.status == ApplicationStatus.pending
          ? null
          : await repository.applicant(owner);
      if (!_current(scope, owner)) return;
      state = ApplicationReady(app, applicant: applicant);
    } catch (_) {
      if (_current(scope, owner)) state = const ApplicationError();
    }
  }

  Future<void> submit(
    ApplicationReady original,
    ApplicationEntries entries,
  ) async {
    final scope = ref;
    final owner = citizenProfileOwner(
      scope.read(accountResolutionProvider),
      scope.read(authenticationControllerProvider),
    );
    if (owner == null ||
        !identical(state, original) ||
        original.submitting ||
        original.application?.status == ApplicationStatus.pending ||
        !entries.complete) {
      return;
    }
    state = ApplicationReady(
      original.application,
      applicant: original.applicant,
      submitting: true,
    );
    try {
      await scope
          .read(lawyerApplicationRepositoryProvider)
          .submit(owner, entries, before: original.application?.barCardPath);
      if (!_current(scope, owner)) return;
      _forgetProfile(scope);
      // A successful RPC alone does not create an applicant-side role grant.
      // The screen stays open and shows the status the server returns.
      await reload();
    } on BarCardNotSent {
      if (!_current(scope, owner)) return;
      state = ApplicationReady(
        original.application,
        applicant: original.applicant,
        photoFailed: true,
      );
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
