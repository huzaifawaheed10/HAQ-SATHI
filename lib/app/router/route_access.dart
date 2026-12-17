import '../../features/account/domain/account_status.dart';
import '../../features/account/presentation/account_resolution_controller.dart';
import '../../features/auth/presentation/authentication_state.dart';

enum RouteRequirement { public, citizen, lawyer, admin }

// The text for this version is approved for development testing only.
const reviewedDevelopmentConsentVersion = 'privacy-safety-v1';

bool hasReviewedCurrentConsent(AccountStatus account) =>
    account.hasCurrentConsent &&
    account.requiredConsentVersion == reviewedDevelopmentConsentVersion;

/// Entry routes only; protected role routes must also use routeAccessRedirect.
String? entryRedirect(
  String path,
  AccountResolutionState resolution,
  AuthenticationState auth,
) {
  const routes = {'/', '/auth', '/account', '/consent'};
  if (!routes.contains(path)) return '/';
  if (resolution is AccountLoading) {
    return path == '/' || path == '/account' ? null : '/account';
  }
  if (resolution is AccountResolutionError &&
      auth is! AuthenticationRecoverableFailure) {
    return path == '/account' ? null : '/account';
  }
  if (resolution is AccountReady) {
    final account = resolution.account;
    final restricted =
        !account.isActive ||
        (account.role == AccountRole.lawyer &&
            account.lawyerStatus != LawyerApplicationStatus.verified);
    final activeSuspendedLawyer =
        account.isActive &&
        account.role == AccountRole.lawyer &&
        account.lawyerStatus == LawyerApplicationStatus.suspended;
    final consentRequired = !hasReviewedCurrentConsent(account);
    final destination =
        (!restricted || activeSuspendedLawyer) && consentRequired
        ? '/consent'
        : '/account';
    return path == destination ? null : destination;
  }
  if (path == '/' || path == '/auth') return null;
  return '/auth';
}

/// Return to the existing public start route until a protected screen exists.
/// RLS and server RPCs remain the security boundary.
String? routeAccessRedirect(
  String path,
  RouteRequirement requirement,
  AccountResolutionState resolution,
) {
  if (requirement == RouteRequirement.public) return null;
  if (path == '/') throw StateError('The fallback route must remain public');
  if (resolution is! AccountReady) return '/';
  final account = resolution.account;
  final allowed =
      account.isActive &&
      hasReviewedCurrentConsent(account) &&
      switch (requirement) {
        RouteRequirement.public => true,
        RouteRequirement.citizen =>
          account.role == AccountRole.citizen &&
              account.lawyerStatus != LawyerApplicationStatus.suspended,
        RouteRequirement.lawyer =>
          account.role == AccountRole.lawyer &&
              account.lawyerStatus == LawyerApplicationStatus.verified,
        RouteRequirement.admin => account.role == AccountRole.admin,
      };
  return allowed ? null : '/';
}
