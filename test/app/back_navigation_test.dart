import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/design_frames.dart';
import '../support/feature_test_harness.dart';
import '../support/profile_fakes.dart';

const _pending = AccountStatus(
  role: AccountRole.citizen,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.pending,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

/// The home tab of each account, and the other screens a tab or a link opens
/// in its place.
const _screens = <(String, AccountStatus, String, List<String>)>[
  (
    'citizen',
    eligibleCitizen,
    lawyerDirectoryPath,
    [
      citizenRightsPath,
      citizenEmergencyPath,
      citizenHistoryPath,
      citizenProfilePath,
      citizenNoticesPath,
      lawyerApplicationPath,
      lawyerApplicationStatusPath,
      '$citizenRequestSentPath?purpose=legal_issue',
    ],
  ),
  (
    'lawyer',
    verifiedLawyer,
    lawyerRequestsPath,
    [
      lawyerCasesPath,
      lawyerEarningsPath,
      lawyerProfilePath,
      lawyerNewCasePath,
      lawyerNoticesPath,
    ],
  ),
  (
    'admin',
    administrator,
    adminOverviewPath,
    [adminReviewPath, adminReportsPath],
  ),
];

void main() {
  for (final (name, account, home, others) in _screens) {
    for (final screen in others) {
      testWidgets('$name: Back on $screen returns to the home tab', (
        tester,
      ) async {
        final app = await pumpApp(tester, account: account);
        expect(app.path, home);

        await app.go(screen);
        expect(app.path, Uri.parse(screen).path);
        await app.back();

        expect(app.path, home);
        expect(app.closed, 0);
      });
    }

    testWidgets('$name: the phone passes Back on, except on the home tab', (
      tester,
    ) async {
      final app = await pumpApp(tester, account: account);
      expect(app.getsBack, isFalse);
      for (final screen in others) {
        await app.go(screen);
        expect(app.getsBack, isTrue, reason: screen);
        await app.go(home);
        expect(app.getsBack, isFalse, reason: 'home after $screen');
      }
    });

    testWidgets('$name: Back on the home tab closes the app', (tester) async {
      final app = await pumpApp(tester, account: account);
      await app.back();
      expect(app.closed, 1);
      expect(app.path, home);
    });
  }

  testWidgets('Back goes through the tabs in the order they were opened', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await app.tapText('Rights');
    await app.tapText('Emergency');
    await app.tapText('History');
    await app.tapText('Rights');
    expect(app.path, citizenRightsPath);

    await app.back();
    expect(app.path, citizenHistoryPath);
    await app.back();
    expect(app.path, citizenEmergencyPath);
    await app.back();
    expect(app.path, lawyerDirectoryPath);
    expect(app.closed, 0);
    await app.back();
    expect(app.closed, 1);
  });

  testWidgets('the home tab forgets the tabs opened before it', (tester) async {
    final app = await pumpApp(tester);
    await app.tapText('Rights');
    await app.tapText('Lawyers');
    await app.back();
    expect(app.closed, 1);
  });

  testWidgets('an applicant has the status screen as home', (tester) async {
    final app = await pumpApp(tester, account: _pending);
    expect(app.path, lawyerApplicationStatusPath);
    await app.tapText('Lawyers');
    await app.back();
    expect(app.path, lawyerApplicationStatusPath);
    expect(app.closed, 0);
    await app.back();
    expect(app.closed, 1);
  });

  testWidgets('Back leaves a lawyer, a request and a report one at a time', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    for (final last in ['request', 'report']) {
      await app.go('$lawyerDirectoryPath/l1/$last');
      expect(app.getsBack, isTrue);
      await app.back();
      expect(app.path, '$lawyerDirectoryPath/l1');
      expect(app.getsBack, isTrue);
      await app.back();
      expect(app.path, lawyerDirectoryPath);
    }
    expect(app.closed, 0);
  });

  testWidgets('Back goes through the tabs of the admin console', (
    tester,
  ) async {
    final app = await pumpApp(tester, account: administrator);
    await app.tapText('Licenses');
    await app.tapText('Reports');
    expect(find.text('Open reports'), findsOneWidget);
    expect(app.getsBack, isTrue);

    await app.back();
    expect(find.text('Open licence review'), findsOneWidget);
    await app.back();
    expect(find.text('Lawyers pending'), findsOneWidget);
    expect(app.closed, 0);
    expect(app.getsBack, isFalse);
    await app.back();
    expect(app.closed, 1);
  });

  testWidgets('the Overview tab forgets the admin tabs opened before it', (
    tester,
  ) async {
    final app = await pumpApp(tester, account: administrator);
    await app.tapText('Reports');
    await app.tapText('Overview');
    await app.back();
    expect(app.closed, 1);
  });

  testWidgets('Back from a licence review keeps the Licenses tab open', (
    tester,
  ) async {
    final app = await pumpApp(tester, account: administrator);
    await app.tapText('Licenses');
    await app.tapText('Open licence review');
    expect(app.path, adminReviewPath);
    await app.back();
    expect(app.path, adminOverviewPath);
    expect(find.text('Open licence review'), findsOneWidget);
  });

  testWidgets('Back from the reports keeps the Reports tab open', (
    tester,
  ) async {
    final app = await pumpApp(tester, account: administrator);
    await app.tapText('Reports');
    await app.tapText('Open reports');
    expect(app.path, adminReportsPath);
    await app.back();
    expect(app.path, adminOverviewPath);
    expect(find.text('Open reports'), findsOneWidget);
  });

  testWidgets('Back on the application form returns to the status screen', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await app.go(citizenHistoryPath);
    await app.tapText('My Profile');
    await app.tapText('Lawyer application');
    await app.tapText('Start your application');
    expect(app.path, lawyerApplicationPath);

    // The button at the end of the form, not the arrow or the phone's button.
    await app.tap(find.widgetWithText(TextButton, 'Back'));
    expect(app.path, lawyerApplicationStatusPath);
    await app.back();
    expect(app.path, citizenProfilePath);
    await app.back();
    expect(app.path, citizenHistoryPath);
  });

  testWidgets('Back on the sign-in screen returns to the start screen', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await app.session.signOut();
    await settle(tester);
    expect(app.path, '/auth');
    await app.back();
    expect(app.path, '/');
    expect(app.closed, 0);
    await app.back();
    expect(app.closed, 1);
  });
}
