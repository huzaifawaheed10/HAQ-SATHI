import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
import '../../account/domain/account_status.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/presentation/authentication_controller.dart';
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
  const ApplicationReady(this.application, {this.submitting = false});
  final LawyerApplication? application;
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
    final resolution = ref.watch(accountResolutionProvider);
    final owner = citizenProfileOwner(
      resolution,
      ref.watch(authenticationControllerProvider),
    );
    if (owner == null || resolution is! AccountReady) {
      return const ApplicationError();
    }
    unawaited(
      _load(
        ref,
        owner,
        resolution.account.lawyerStatus,
        ref.watch(lawyerApplicationRepositoryProvider),
      ),
    );
    return const ApplicationLoading();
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
      state = ApplicationReady(app);
    } catch (_) {
      if (_current(scope, owner)) state = const ApplicationError();
    }
  }

  Future<void> submit(
    ApplicationReady original,
    String license,
    String council,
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
        !validApplicationField(license, 120) ||
        !validApplicationField(council, 160)) {
      return;
    }
    state = ApplicationReady(original.application, submitting: true);
    try {
      await scope
          .read(lawyerApplicationRepositoryProvider)
          .submit(owner, license.trim(), council.trim());
      if (!_current(scope, owner)) return;
      // Refresh server role and status, then read the application again. A
      // successful RPC alone does not create an applicant-side role grant.
      // The screen stays open and shows the status the server returns.
      scope.read(accountResolutionProvider.notifier).refreshCurrentAccount();
    } catch (_) {
      // The RPC may have committed even if its reply was lost. Do not allow
      // a repeat submission until both account and application are reloaded.
      if (_current(scope, owner)) {
        state = const ApplicationError(uncertain: true);
      }
    }
  }
}
