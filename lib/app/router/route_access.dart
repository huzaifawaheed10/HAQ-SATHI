import '../../features/account/domain/account_status.dart';
import '../../features/account/presentation/account_resolution_controller.dart';
import '../../features/auth/presentation/authentication_state.dart';

enum RouteRequirement { public, citizen, lawyer, admin }

// The text for this version is approved for development testing only.
const reviewedDevelopmentConsentVersion = 'privacy-safety-v1';
// The terms of use in assets/content/terms.json, not yet reviewed.
const reviewedTermsVersion = 'terms-v1';
const citizenProfilePath = '/citizen/profile';
const citizenHistoryPath = '/citizen/history';
const lawyerProfilePath = '/lawyer/profile';
const lawyerRequestsPath = '/lawyer/requests';
const lawyerCasesPath = '/lawyer/cases';
const lawyerApplicationPath = '/citizen/lawyer-application';
const lawyerApplicationStatusPath = '/citizen/lawyer-application/status';
const lawyerDirectoryPath = '/citizen/lawyers';
// Not below the path above: what follows it is the id of a lawyer.
const nearbyLawyersPath = '/citizen/nearby-lawyers';
const lawyerFiltersPath = '/citizen/lawyer-filters';
const adminReviewPath = '/admin/lawyer-applications';
const citizenRightsPath = '/citizen/rights';
const citizenEmergencyPath = '/citizen/emergency';
const citizenRequestSentPath = '/citizen/request-sent';
const lawyerEarningsPath = '/lawyer/earnings';
const lawyerNewCasePath = '/lawyer/cases/new';
const citizenNoticesPath = '/citizen/notices';
const lawyerNoticesPath = '/lawyer/notices';
const adminOverviewPath = '/admin/overview';
const adminReportsPath = '/admin/reports';
const adminContentPath = '/admin/content';

/// One licence application, by its `id` in the query.
const adminApplicationPath = '/admin/application';
const forgotPasswordPath = '/auth/forgot-password';
const aboutYouPath = '/welcome';
const privacyPolicyPath = '/privacy';
const termsPath = '/terms';
const blockedPeoplePath = '/blocked';
const settingsPath = '/settings';

/// Gate for the feature screens added after the first routing slice. Each one
/// reuses the same owner check as its existing peers.
bool featureRouteAllowed(
  String path,
  AccountResolutionState resolution,
  AuthenticationState auth,
) {
  if (path == citizenRequestSentPath ||
      path == citizenNoticesPath ||
      path == nearbyLawyersPath ||
      path == lawyerFiltersPath) {
    return citizenProfileOwner(resolution, auth) != null;
  }
  if (path == lawyerEarningsPath ||
      path == lawyerNewCasePath ||
      path == lawyerNoticesPath) {
    return lawyerProfileOwner(resolution, auth) != null;
  }
  if (path == adminOverviewPath ||
      path == adminReportsPath ||
      path == adminContentPath ||
      path == adminApplicationPath) {
    return adminReviewOwner(resolution, auth) != null;
  }
  if (path == blockedPeoplePath || path == settingsPath) {
    return citizenProfileOwner(resolution, auth) != null ||
        lawyerProfileOwner(resolution, auth) != null ||
        (path == settingsPath && adminReviewOwner(resolution, auth) != null);
  }
  return false;
}

String? adminReviewOwner(
  AccountResolutionState resolution,
  AuthenticationState auth,
) {
  if (resolution is! AccountReady ||
      auth is! AuthenticationAuthenticated ||
      auth.identity.userId != resolution.userId ||
      resolution.userId.isEmpty ||
      routeAccessRedirect(
            adminReviewPath,
            RouteRequirement.admin,
            resolution,
          ) !=
          null) {
    return null;
  }
  return resolution.userId;
}

/// The privacy text and the terms of use are both accepted.
bool hasReviewedCurrentConsent(AccountStatus account) =>
    account.hasCurrentConsent &&
    account.hasAcceptedTerms &&
    account.requiredConsentVersion == reviewedDevelopmentConsentVersion;

/// Client-side routing gate; database authorization remains authoritative.
String? lawyerProfileOwner(
  AccountResolutionState resolution,
  AuthenticationState auth,
) {
  if (resolution is! AccountReady ||
      auth is! AuthenticationAuthenticated ||
      auth.identity.userId != resolution.userId ||
      resolution.userId.isEmpty ||
      routeAccessRedirect(
            lawyerProfilePath,
            RouteRequirement.lawyer,
            resolution,
          ) !=
          null) {
    return null;
  }
  return resolution.userId;
}

/// One gate for the route, its entry button and all profile operations.
String? citizenProfileOwner(
  AccountResolutionState resolution,
  AuthenticationState auth,
) {
  if (resolution is! AccountReady ||
      auth is! AuthenticationAuthenticated ||
      auth.identity.userId != resolution.userId ||
      resolution.userId.isEmpty ||
      routeAccessRedirect(
            citizenProfilePath,
            RouteRequirement.citizen,
            resolution,
          ) !=
          null) {
    return null;
  }
  return resolution.userId;
}

/// The screen the app opens first for this account, and the only one Back
/// closes the app from: the home tab or, before there is one, the start,
/// consent or account screen.
String homePath(AccountResolutionState resolution, AuthenticationState auth) =>
    entryRedirect('/', resolution, auth) ?? '/';

String? entryRedirect(
  String path,
  AccountResolutionState resolution,
  AuthenticationState auth,
) {
  // These need no account, no consent and no internet.
  if (path == citizenRightsPath ||
      path == citizenEmergencyPath ||
      path == privacyPolicyPath ||
      path == termsPath) {
    return null;
  }
  final isPortfolio =
      path.startsWith('$lawyerDirectoryPath/') &&
      path.split('/').length == 4 &&
      path.split('/').last.isNotEmpty;
  final isReport =
      path.startsWith('$lawyerDirectoryPath/') &&
      path.split('/').length == 5 &&
      path.split('/')[3].isNotEmpty &&
      path.split('/').last == 'report';
  final isRequest =
      path.startsWith('$lawyerDirectoryPath/') &&
      path.split('/').length == 5 &&
      path.split('/')[3].isNotEmpty &&
      path.split('/').last == 'request';
  const routes = {
    '/',
    '/auth',
    forgotPasswordPath,
    '/account',
    '/consent',
    citizenProfilePath,
    citizenHistoryPath,
    lawyerProfilePath,
    lawyerRequestsPath,
    lawyerCasesPath,
    lawyerApplicationPath,
    lawyerApplicationStatusPath,
    lawyerDirectoryPath,
    nearbyLawyersPath,
    lawyerFiltersPath,
    adminReviewPath,
    citizenRightsPath,
    citizenEmergencyPath,
    citizenRequestSentPath,
    lawyerEarningsPath,
    lawyerNewCasePath,
    citizenNoticesPath,
    lawyerNoticesPath,
    adminOverviewPath,
    adminReportsPath,
    adminContentPath,
    adminApplicationPath,
    aboutYouPath,
    privacyPolicyPath,
    termsPath,
    blockedPeoplePath,
    settingsPath,
  };
  if (_welcomePending(resolution, auth)) {
    return path == aboutYouPath ? null : aboutYouPath;
  }
  if (featureRouteAllowed(path, resolution, auth)) return null;
  if (path == adminReviewPath && adminReviewOwner(resolution, auth) != null) {
    return null;
  }
  // The application and its status are for citizens only: with no
  // application, or a pending or rejected one (the citizen gate's statuses).
  if ((path == lawyerApplicationPath || path == lawyerApplicationStatusPath) &&
      citizenProfileOwner(resolution, auth) != null) {
    return null;
  }
  if ((path == lawyerDirectoryPath || isPortfolio || isReport || isRequest) &&
      citizenProfileOwner(resolution, auth) != null) {
    return null;
  }
  if (!routes.contains(path) && !isPortfolio && !isReport && !isRequest) {
    return '/';
  }
  if ((path == citizenProfilePath || path == citizenHistoryPath) &&
      citizenProfileOwner(resolution, auth) != null) {
    return null;
  }
  if ((path == lawyerProfilePath ||
          path == lawyerRequestsPath ||
          path == lawyerCasesPath) &&
      lawyerProfileOwner(resolution, auth) != null) {
    return null;
  }
  if (resolution is AccountLoading) {
    // Until the account is known, wait on the start screen. Once it is ready
    // the rules below choose the first screen, so no one is left on Account.
    return path == '/' ? null : '/';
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
    final String destination;
    if ((!restricted || activeSuspendedLawyer) && consentRequired) {
      destination = '/consent';
    } else if (restricted) {
      destination = '/account';
    } else {
      destination = _landingPath(resolution, auth);
    }
    if (path == destination) return null;
    // A ready account is never sent to the holding page and no screen links
    // to it. One already there is not moved; the registration choice on that
    // page sends the user on when it is used.
    if (path == '/account' && destination != '/consent') return null;
    return destination;
  }
  return path == '/auth' || path == forgotPasswordPath ? null : '/auth';
}

/// A citizen who just signed in passes "About you" before anything else. It
/// asks nothing when a name is saved, and sends the Lawyer card on to the
/// application.
bool _welcomePending(
  AccountResolutionState resolution,
  AuthenticationState auth,
) {
  if (resolution is! AccountReady || auth is! AuthenticationAuthenticated) {
    return false;
  }
  final attempt = auth.attempt;
  return attempt != null &&
      attempt.userId == resolution.userId &&
      attempt.validAt(DateTime.now()) &&
      resolution.account.lawyerStatus == null &&
      citizenProfileOwner(resolution, auth) != null;
}

/// The first screen for a ready, consented, unrestricted account. Each landing
/// must pass the same owner gate as its route; anything else stays on Account.
String _landingPath(AccountReady resolution, AuthenticationState auth) {
  if (citizenProfileOwner(resolution, auth) != null) {
    // An applicant keeps the Citizen role; while the application is pending
    // or rejected, its status is their home. Without one: Find a lawyer.
    return switch (resolution.account.lawyerStatus) {
      LawyerApplicationStatus.pending ||
      LawyerApplicationStatus.rejected => lawyerApplicationStatusPath,
      _ => lawyerDirectoryPath,
    };
  }
  if (lawyerProfileOwner(resolution, auth) != null) {
    return lawyerRequestsPath;
  }
  if (adminReviewOwner(resolution, auth) != null) {
    return adminOverviewPath;
  }
  return '/account';
}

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
              (account.lawyerStatus == null ||
                  account.lawyerStatus == LawyerApplicationStatus.pending ||
                  account.lawyerStatus == LawyerApplicationStatus.rejected),
        RouteRequirement.lawyer =>
          account.role == AccountRole.lawyer &&
              account.lawyerStatus == LawyerApplicationStatus.verified,
        RouteRequirement.admin => account.role == AccountRole.admin,
      };
  return allowed ? null : '/';
}
