import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';

AccountReady ready({
  AccountRole role = AccountRole.citizen,
  bool active = true,
  bool consent = true,
  String version = 'privacy-safety-v1',
  LawyerApplicationStatus? lawyer,
}) => AccountReady(
  'synthetic',
  AccountStatus(
    role: role,
    isActive: active,
    lawyerStatus: lawyer,
    requiredConsentVersion: version,
    hasCurrentConsent: consent,
  ),
);

void main() {
  const auth = AuthenticationAuthenticated(AuthenticationIdentity('synthetic'));

  test(
    'active suspended lawyer can review consent but never enter lawyer routes',
    () {
      final outdated = ready(
        role: AccountRole.lawyer,
        lawyer: LawyerApplicationStatus.suspended,
        consent: false,
      );
      final renewed = ready(
        role: AccountRole.lawyer,
        lawyer: LawyerApplicationStatus.suspended,
      );
      final inactive = ready(
        role: AccountRole.lawyer,
        lawyer: LawyerApplicationStatus.suspended,
        active: false,
        consent: false,
      );
      expect(entryRedirect('/account', outdated, auth), '/consent');
      expect(entryRedirect('/consent', outdated, auth), isNull);
      expect(
        routeAccessRedirect('/lawyer', RouteRequirement.lawyer, outdated),
        '/',
      );
      expect(entryRedirect('/consent', renewed, auth), '/account');
      expect(
        routeAccessRedirect('/lawyer', RouteRequirement.lawyer, renewed),
        '/',
      );
      expect(entryRedirect('/consent', inactive, auth), '/account');
    },
  );
  test('public start remains accessible in every resolution state', () {
    for (final state in [
      const AccountLoading(),
      const AccountSignedOut(),
      const AccountResolutionError(),
      ready(active: false),
    ]) {
      expect(routeAccessRedirect('/', RouteRequirement.public, state), isNull);
    }
  });

  test('protected routes fail closed while signed out, loading or failed', () {
    for (final state in [
      const AccountLoading(),
      const AccountSignedOut(),
      const AccountResolutionError(),
    ]) {
      expect(
        routeAccessRedirect('/test', RouteRequirement.citizen, state),
        '/',
      );
      expect(routeAccessRedirect('/', RouteRequirement.public, state), isNull);
    }
  });

  test(
    'active, current, recognized consent and matching role are required',
    () {
      expect(
        routeAccessRedirect('/citizen', RouteRequirement.citizen, ready()),
        isNull,
      );
      expect(
        routeAccessRedirect(
          '/citizen',
          RouteRequirement.citizen,
          ready(lawyer: LawyerApplicationStatus.pending),
        ),
        isNull,
      );
      expect(
        routeAccessRedirect(
          '/citizen',
          RouteRequirement.citizen,
          ready(lawyer: LawyerApplicationStatus.rejected),
        ),
        isNull,
      );
      expect(
        routeAccessRedirect(
          '/citizen',
          RouteRequirement.citizen,
          ready(active: false),
        ),
        '/',
      );
      expect(
        routeAccessRedirect(
          '/citizen',
          RouteRequirement.citizen,
          ready(consent: false),
        ),
        '/',
      );
      expect(
        routeAccessRedirect(
          '/citizen',
          RouteRequirement.citizen,
          ready(version: 'unreviewed-v2'),
        ),
        '/',
      );
      expect(
        routeAccessRedirect(
          '/citizen',
          RouteRequirement.citizen,
          ready(role: AccountRole.admin),
        ),
        '/',
      );
      expect(
        routeAccessRedirect(
          '/admin',
          RouteRequirement.admin,
          ready(role: AccountRole.admin),
        ),
        isNull,
      );
      expect(
        routeAccessRedirect('/admin', RouteRequirement.admin, ready()),
        '/',
      );
    },
  );

  test('lawyer routes require the lawyer role and verified credentials', () {
    expect(
      routeAccessRedirect(
        '/lawyer',
        RouteRequirement.lawyer,
        ready(
          role: AccountRole.lawyer,
          lawyer: LawyerApplicationStatus.verified,
        ),
      ),
      isNull,
    );
    for (final status in [
      null,
      LawyerApplicationStatus.pending,
      LawyerApplicationStatus.rejected,
      LawyerApplicationStatus.suspended,
    ]) {
      expect(
        routeAccessRedirect(
          '/lawyer',
          RouteRequirement.lawyer,
          ready(role: AccountRole.lawyer, lawyer: status),
        ),
        '/',
      );
    }
    expect(
      routeAccessRedirect(
        '/lawyer',
        RouteRequirement.lawyer,
        ready(lawyer: LawyerApplicationStatus.verified),
      ),
      '/',
    );
  });

  test(
    'misconfiguring the fallback as protected fails rather than looping',
    () {
      expect(
        () => routeAccessRedirect(
          '/',
          RouteRequirement.admin,
          const AccountSignedOut(),
        ),
        throwsStateError,
      );
    },
  );

  test('a citizen and a lawyer each open only their own notices', () {
    final lawyer = ready(
      role: AccountRole.lawyer,
      lawyer: LawyerApplicationStatus.verified,
    );
    expect(entryRedirect(citizenNoticesPath, ready(), auth), isNull);
    expect(
      entryRedirect(lawyerNoticesPath, ready(), auth),
      lawyerDirectoryPath,
    );
    expect(entryRedirect(lawyerNoticesPath, lawyer, auth), isNull);
    expect(entryRedirect(citizenNoticesPath, lawyer, auth), lawyerRequestsPath);
    for (final path in [citizenNoticesPath, lawyerNoticesPath]) {
      expect(
        entryRedirect(path, ready(role: AccountRole.admin), auth),
        adminOverviewPath,
      );
      expect(entryRedirect(path, ready(active: false), auth), '/account');
      expect(entryRedirect(path, ready(consent: false), auth), '/consent');
      expect(
        entryRedirect(
          path,
          const AccountSignedOut(),
          const AuthenticationUnauthenticated(),
        ),
        '/auth',
      );
    }
  });

  test('the application status page is for citizens who may apply', () {
    for (final lawyer in [
      null,
      LawyerApplicationStatus.pending,
      LawyerApplicationStatus.rejected,
    ]) {
      final citizen = ready(lawyer: lawyer);
      expect(entryRedirect(lawyerApplicationStatusPath, citizen, auth), isNull);
      // An applicant lands on the status; a citizen who has not applied
      // lands on Find a lawyer.
      expect(
        entryRedirect('/', citizen, auth),
        lawyer == null ? lawyerDirectoryPath : lawyerApplicationStatusPath,
      );
    }
    expect(
      entryRedirect(
        lawyerApplicationStatusPath,
        ready(
          role: AccountRole.lawyer,
          lawyer: LawyerApplicationStatus.verified,
        ),
        auth,
      ),
      lawyerRequestsPath,
    );
    // Inactive and suspended accounts keep the Account page.
    expect(
      entryRedirect(lawyerApplicationStatusPath, ready(active: false), auth),
      '/account',
    );
    expect(
      entryRedirect(
        lawyerApplicationStatusPath,
        ready(
          role: AccountRole.lawyer,
          lawyer: LawyerApplicationStatus.suspended,
        ),
        auth,
      ),
      '/account',
    );
    expect(
      entryRedirect(
        lawyerApplicationStatusPath,
        const AccountSignedOut(),
        const AuthenticationUnauthenticated(),
      ),
      '/auth',
    );
  });
}
