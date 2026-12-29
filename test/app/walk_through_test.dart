import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/locale/app_locale_controller.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/design_frames.dart' show verifiedLawyer;
import '../support/profile_fakes.dart';

AccountStatus _account(
  AccountRole role, {
  LawyerApplicationStatus? status,
  bool active = true,
  bool consent = true,
}) => AccountStatus(
  role: role,
  isActive: active,
  lawyerStatus: status,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: consent,
);

final _admin = _account(AccountRole.admin);
final _suspended = _account(
  AccountRole.lawyer,
  status: LawyerApplicationStatus.suspended,
);

/// Every screen each kind of account can open.
final _screens = <String, (AccountStatus, bool signedIn, List<String>)>{
  'a guest': (
    eligibleCitizen,
    false,
    [
      '/auth',
      privacyPolicyPath,
      termsPath,
      citizenRightsPath,
      citizenEmergencyPath,
    ],
  ),
  'a citizen': (
    eligibleCitizen,
    true,
    [
      lawyerDirectoryPath,
      '$lawyerDirectoryPath/l1',
      '$lawyerDirectoryPath/l1/request',
      '$lawyerDirectoryPath/l1/report',
      citizenRequestSentPath,
      citizenRightsPath,
      citizenEmergencyPath,
      citizenHistoryPath,
      citizenProfilePath,
      citizenNoticesPath,
      lawyerApplicationPath,
      lawyerApplicationStatusPath,
    ],
  ),
  'a lawyer': (
    verifiedLawyer,
    true,
    [
      lawyerRequestsPath,
      lawyerCasesPath,
      lawyerNewCasePath,
      lawyerEarningsPath,
      lawyerProfilePath,
      lawyerNoticesPath,
      citizenRightsPath,
      citizenEmergencyPath,
    ],
  ),
  'an admin': (
    _admin,
    true,
    [
      adminOverviewPath,
      adminReportsPath,
      adminReviewPath,
      adminContentPath,
      '$adminApplicationPath?id=a0',
      citizenRightsPath,
      citizenEmergencyPath,
    ],
  ),
  'a suspended lawyer': (
    _suspended,
    true,
    ['/account', citizenRightsPath, citizenEmergencyPath],
  ),
  'an inactive account': (
    _account(AccountRole.citizen, active: false),
    true,
    ['/account', citizenRightsPath, citizenEmergencyPath],
  ),
  'a citizen who has not accepted the privacy text': (
    _account(AccountRole.citizen, consent: false),
    true,
    ['/consent', citizenRightsPath, citizenEmergencyPath],
  ),
};

class _Rejected implements LawyerApplicationRepository {
  @override
  Future<LawyerApplication?> load(String userId) async =>
      const LawyerApplication(
        status: ApplicationStatus.rejected,
        license: 'S-1',
        barCouncil: 'Synthetic Council',
        rejectionReason: 'Synthetic reason',
      );

  @override
  Future<Applicant> applicant(String userId) async => (
    name: 'Synthetic Person',
    city: 'Peshawar',
    areas: const <LawyerPracticeArea>[],
  );

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// A tab bar, a back arrow or a button.
bool _hasAWayOut() => [
  find.byType(NavigationBar),
  find.byType(BottomNavigationBar),
  find.byType(BackButton),
  find.byWidgetPredicate(
    (widget) => widget is ButtonStyleButton && widget.onPressed != null,
  ),
  find.byType(InkWell),
].any((finder) => finder.evaluate().isNotEmpty);

Future<void> _inUrdu(RunningApp app, String language) async {
  app.container.read(appLocaleProvider.notifier).select(language);
  await app.wait(const Duration(seconds: 1));
}

void main() {
  for (final language in ['en', 'ur']) {
    group('in $language', () {
      for (final MapEntry(key: who, value: (account, signedIn, paths))
          in _screens.entries) {
        testWidgets('$who has a way out of every screen', (tester) async {
          final dead = <String>[];
          for (final path in paths) {
            final app = await pumpApp(
              tester,
              account: account,
              signedIn: signedIn,
            );
            await _inUrdu(app, language);
            final home = app.path;
            if (path != home) {
              app.router.push(path);
              await app.wait(const Duration(seconds: 1));
            }
            if (app.path != Uri.parse(path).path) {
              dead.add('$path gave ${app.path}');
            }
            if (!_hasAWayOut()) dead.add('$path has no control');
            // Back from a screen that is not the first one stays in the app.
            if (app.path != home) {
              await app.back();
              if (app.closed > 0) dead.add('Back closes the app on $path');
              if (app.path == path) dead.add('Back does nothing on $path');
            }
          }
          expect(dead, isEmpty);
        });
      }

      Future<RunningApp> start(
        WidgetTester tester,
        AccountStatus account,
      ) async {
        final app = await pumpApp(tester, account: account);
        await _inUrdu(app, language);
        return app;
      }

      Future<void> becomes(RunningApp app, AccountStatus account) async {
        app.session.status = account;
        await app.leaveAndReturn();
      }

      testWidgets('approval while the app is open opens the lawyer screens', (
        tester,
      ) async {
        final app = await start(
          tester,
          _account(
            AccountRole.citizen,
            status: LawyerApplicationStatus.pending,
          ),
        );
        await app.go(lawyerApplicationStatusPath);
        await becomes(app, verifiedLawyer);
        expect(app.path, lawyerRequestsPath);
      });

      testWidgets('a suspension and a reinstatement move the lawyer', (
        tester,
      ) async {
        final app = await start(tester, verifiedLawyer);
        expect(app.path, lawyerRequestsPath);
        await becomes(app, _suspended);
        expect(app.path, '/account');
        await becomes(app, verifiedLawyer);
        expect(app.path, lawyerRequestsPath);
      });

      testWidgets('a rejected person can open the form and send again', (
        tester,
      ) async {
        final app = await pumpApp(
          tester,
          account: _account(
            AccountRole.citizen,
            status: LawyerApplicationStatus.rejected,
          ),
          overrides: [
            lawyerApplicationRepositoryProvider.overrideWithValue(_Rejected()),
          ],
        );
        await _inUrdu(app, language);
        await app.go(lawyerApplicationStatusPath);
        await app.tap(find.byType(FilledButton));
        expect(app.path, lawyerApplicationPath);
        await app.back();
        expect(app.path, lawyerApplicationStatusPath);
      });

      testWidgets('a second person does not land on the first one\'s page', (
        tester,
      ) async {
        final app = await start(tester, eligibleCitizen);
        await app.go(citizenProfilePath);
        await app.session.signOut();
        await app.wait(const Duration(seconds: 1));
        expect(app.path, '/auth');
        app.session.switchTo('second');
        await app.wait(const Duration(seconds: 1));
        expect(app.path, isNot(citizenProfilePath));
        expect(app.path, isNot(citizenHistoryPath));
      });
    });
  }
}
