import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:haqsathi/features/auth/domain/oauth_attempt.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';

AccountReady _ready({
  AccountRole role = AccountRole.citizen,
  LawyerApplicationStatus? lawyer,
  bool active = true,
  bool consent = true,
}) => AccountReady(
  'synthetic',
  AccountStatus(
    role: role,
    isActive: active,
    lawyerStatus: lawyer,
    requiredConsentVersion: reviewedDevelopmentConsentVersion,
    hasCurrentConsent: consent,
  ),
);

const _signedIn = AuthenticationAuthenticated(
  AuthenticationIdentity('synthetic'),
);

void main() {
  group('landing for ready accounts', () {
    test('a citizen lands on Find a lawyer, not the holding page', () {
      final citizen = _ready();
      expect(entryRedirect('/', citizen, _signedIn), lawyerDirectoryPath);
      expect(entryRedirect('/auth', citizen, _signedIn), lawyerDirectoryPath);
      expect(entryRedirect('/account', citizen, _signedIn), isNull);
    });

    test('a pending or rejected lawyer application lands on its status', () {
      for (final status in [
        LawyerApplicationStatus.pending,
        LawyerApplicationStatus.rejected,
      ]) {
        final applicant = _ready(lawyer: status);
        expect(
          entryRedirect('/', applicant, _signedIn),
          lawyerApplicationStatusPath,
        );
        expect(
          entryRedirect('/auth', applicant, _signedIn),
          lawyerApplicationStatusPath,
        );
        // Still a citizen: the citizen screens stay open to them.
        expect(
          entryRedirect(lawyerDirectoryPath, applicant, _signedIn),
          isNull,
        );
        expect(entryRedirect(citizenProfilePath, applicant, _signedIn), isNull);
      }
    });

    test('a verified lawyer lands on Requests', () {
      final lawyer = _ready(
        role: AccountRole.lawyer,
        lawyer: LawyerApplicationStatus.verified,
      );
      expect(entryRedirect('/', lawyer, _signedIn), lawyerRequestsPath);
      expect(entryRedirect('/account', lawyer, _signedIn), isNull);
    });

    test('an admin lands on Admin Overview, not a citizen screen', () {
      final admin = _ready(role: AccountRole.admin);
      expect(entryRedirect('/', admin, _signedIn), adminOverviewPath);
      expect(entryRedirect('/account', admin, _signedIn), isNull);
    });

    test('an admin who fails the admin gate stays on the holding page', () {
      final admin = _ready(role: AccountRole.admin);
      const otherUser = AuthenticationAuthenticated(
        AuthenticationIdentity('someone-else'),
      );
      expect(entryRedirect('/', admin, otherUser), '/account');
    });

    test('restricted accounts stay on the holding page', () {
      expect(
        entryRedirect(
          '/',
          _ready(
            role: AccountRole.lawyer,
            lawyer: LawyerApplicationStatus.suspended,
          ),
          _signedIn,
        ),
        '/account',
      );
      expect(entryRedirect('/', _ready(active: false), _signedIn), '/account');
    });

    test('an account with outdated consent still goes to consent first', () {
      expect(entryRedirect('/', _ready(consent: false), _signedIn), '/consent');
    });

    test('a citizen-role account that fails the citizen gate is not sent to Find a lawyer', () {
      final ineligible = _ready(lawyer: LawyerApplicationStatus.verified);
      expect(entryRedirect('/', ineligible, _signedIn), '/account');
    });
  });

  group('while the account loads', () {
    test('every screen waits on the start screen, Account included', () {
      for (final path in [
        '/auth',
        '/account',
        '/consent',
        lawyerDirectoryPath,
        citizenHistoryPath,
        citizenProfilePath,
      ]) {
        expect(entryRedirect(path, const AccountLoading(), _signedIn), '/');
      }
      expect(entryRedirect('/', const AccountLoading(), _signedIn), isNull);
    });

    test('a fresh sign-in reaches Find a lawyer, not the holding page', () {
      // Sign-in hands over to the start screen while the account loads; the
      // start screen then opens the landing once the account is ready.
      expect(entryRedirect('/auth', const AccountLoading(), _signedIn), '/');
      expect(entryRedirect('/', _ready(), _signedIn), lawyerDirectoryPath);
    });
  });

  group('after a sign-in made in this app', () {
    AuthenticationAuthenticated signedInWith({
      DateTime? startedAt,
      String userId = 'synthetic',
    }) => AuthenticationAuthenticated(
      const AuthenticationIdentity('synthetic'),
      attempt: OAuthAttempt(
        startedAt: startedAt ?? DateTime.now().toUtc(),
        provider: 'google',
        userId: userId,
      ),
    );

    test('a new citizen passes "About you" first', () {
      final pending = signedInWith();
      for (final path in ['/', '/auth', lawyerDirectoryPath]) {
        expect(entryRedirect(path, _ready(), pending), aboutYouPath);
      }
      expect(entryRedirect(aboutYouPath, _ready(), pending), isNull);
    });

    test('the privacy page still comes first', () {
      expect(
        entryRedirect('/', _ready(consent: false), signedInWith()),
        '/consent',
      );
    });

    test('a lawyer, an admin and an applicant go to their own home', () {
      final pending = signedInWith();
      final lawyer = _ready(
        role: AccountRole.lawyer,
        lawyer: LawyerApplicationStatus.verified,
      );
      expect(entryRedirect('/', lawyer, pending), lawyerRequestsPath);
      expect(
        entryRedirect('/', _ready(role: AccountRole.admin), pending),
        adminOverviewPath,
      );
      expect(
        entryRedirect(
          '/',
          _ready(lawyer: LawyerApplicationStatus.pending),
          pending,
        ),
        lawyerApplicationStatusPath,
      );
    });

    test('an old try, or one of another person, changes nothing', () {
      for (final other in [
        signedInWith(
          startedAt: DateTime.now().toUtc().subtract(
            const Duration(minutes: 31),
          ),
        ),
        signedInWith(userId: 'someone-else'),
      ]) {
        expect(entryRedirect('/', _ready(), other), lawyerDirectoryPath);
        expect(
          entryRedirect(aboutYouPath, _ready(), other),
          lawyerDirectoryPath,
        );
      }
    });
  });
}
