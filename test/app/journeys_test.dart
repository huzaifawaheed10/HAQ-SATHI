import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/design_frames.dart';
import '../support/fake_server.dart';
import '../support/feature_test_harness.dart';
import '../support/profile_fakes.dart';

/// Each kind of user, from the first screen to signing out. What one screen
/// saves has to show on the next.
void main() {
  late FakeServer server;
  setUp(() => server = FakeServer());

  Finder field(String label) {
    final own = find.widgetWithText(TextField, label);
    return own.evaluate().isNotEmpty
        ? own
        : find.descendant(
            of: find.widgetWithText(LabeledField, label).last,
            matching: find.byType(TextField),
          );
  }

  Future<void> type(RunningApp app, Finder target, String text) async {
    await app.tester.ensureVisible(target);
    await app.tester.enterText(target, text);
    await settle(app.tester);
  }

  Future<void> fillCase(RunningApp app) async {
    await type(app, field('Case title'), 'State vs Khan');
    await type(app, field('Client name'), 'Hamza Tariq');
    await type(app, field('Court / place'), 'District Court');
    await app.tapText('Criminal');
    await app.tapText('Choose a date');
    await app.tap(find.byTooltip('Next month'));
    await app.tapText('15');
    await app.tapText('OK');
    await app.tapText('Choose a time');
    await app.tapText('OK');
    await type(app, field('Fee (Rs.)'), '15000');
  }

  testWidgets('a citizen accepts the terms, asks a lawyer, reports, reads '
      'their rights and signs out', (tester) async {
    final profiles = FakeProfiles();
    final app = await pumpApp(
      tester,
      account: const AccountStatus(
        role: AccountRole.citizen,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: false,
      ),
      overrides: [
        ...server.overrides,
        citizenProfileRepositoryProvider.overrideWithValue(profiles),
      ],
    );
    server.session = app.session;
    expect(app.path, '/consent');
    await app.tapText('I Understand & Enter');
    expect(app.path, lawyerDirectoryPath);

    // A request to a lawyer.
    await app.tapText('Nearby lawyers');
    await app.tapText('Send Request');
    await app.tapText('Legal issue');
    await type(app, find.byType(TextField), 'My landlord kept the deposit.');
    await app.tap(find.widgetWithText(FilledButton, 'Send Request'));
    expect(app.path, citizenRequestSentPath);
    expect(server.requests.single.text, 'My landlord kept the deposit.');
    await app.tapText('View in History');
    expect(app.path, citizenHistoryPath);
    expect(find.textContaining('My landlord kept the deposit.'), findsWidgets);

    // A report about the same lawyer.
    await app.tapText('Lawyers');
    await app.tapText('Nearby lawyers');
    await app.tapText('Profile');
    await app.tapText('Report');
    await app.tapText('Rude or unprofessional');
    await app.tap(find.widgetWithText(FilledButton, 'Send to Admin'));
    await app.tapText('Send');
    expect(find.text('Report sent.'), findsOneWidget);
    expect(server.reports.single.reason, 'Rude or unprofessional');
    await app.back();
    await app.back();
    await app.back();
    expect(app.path, lawyerDirectoryPath);

    // Rights and the emergency guide.
    // The tab, not the tile with the same name.
    await app.tap(find.text('Rights').last);
    await type(app, find.byType(TextField), 'arrest');
    await app.tapText('Find my rights');
    await app.tapText('Synthetic title about arrest and detention');
    expect(
      find.text('Synthetic summary for a layout check. It is not legal text.'),
      findsWidgets,
    );
    await app.back();
    expect(app.path, citizenRightsPath);
    await app.tapText('Emergency');
    expect(app.path, citizenEmergencyPath);

    // The profile, then out.
    await app.tapText('History');
    await app.tap(find.byTooltip('My Profile'));
    await app.tap(find.byTooltip('Change my name'));
    await type(app, find.byType(TextField).first, 'New Name');
    await app.tapText('Save Profile');
    expect(find.text('Profile saved.'), findsOneWidget);
    expect(profiles.details.single.name, 'New Name');
    await app.tapText('More settings');
    await app.tapText('Sign out');
    expect(app.path, '/auth');
    expect(app.closed, 0);
  });

  testWidgets('a lawyer accepts a request, adds a case, works on it and is '
      'paid', (tester) async {
    server.requests.add(FakeRequest('legal_issue', 'A dispute about rent.'));
    final app = await pumpApp(
      tester,
      account: verifiedLawyer,
      overrides: server.overrides,
    );
    expect(app.path, lawyerRequestsPath);
    await app.tapText('Accept');
    expect(server.requests.single.status, 'accepted');
    expect(find.text('Accepted (1)'), findsOneWidget);

    // A new case.
    await app.tapText('Cases');
    expect(find.text('No cases yet.'), findsOneWidget);
    await app.tapText('+ New Case');
    await fillCase(app);
    await app.tapText('Save Case');
    expect(app.path, lawyerCasesPath);
    expect(find.textContaining('State vs Khan'), findsWidgets);
    expect(server.cases.single.draft.feePaisa, 1500000);

    // Work on it.
    await app.tapText('Move to Hearing');
    await app.tap(find.byType(FilledButton).last);
    expect(server.cases.single.stage, CaseStage.hearing);
    await type(app, find.byType(TextField).last, 'Adjourned to Monday.');
    await app.tapText('Post Update');
    await chooseFromMenu(tester, 'View updates');
    expect(find.textContaining('Adjourned to Monday.'), findsOneWidget);
    await app.back();
    expect(app.path, lawyerCasesPath);

    // The fee, recorded on Earnings.
    await app.tapText('Earnings');
    expect(app.path, lawyerEarningsPath);
    await chooseFromMenu(tester, 'Payments');
    await app.tapText('Mark Paid');
    await app.tap(find.byType(FilledButton).last);
    expect(server.cases.single.paid, isTrue);
    expect(find.text('Mark Paid'), findsNothing);

    // Back through the tabs to the home tab, and only then out of the app.
    await app.back();
    expect(app.path, lawyerCasesPath);
    await app.back();
    expect(app.path, lawyerRequestsPath);
    expect(app.closed, 0);
    await app.back();
    expect(app.closed, 1);
  });

  testWidgets('a lawyer shares a case with the citizen of a request, and stops '
      'again', (tester) async {
    server.requests.add(
      FakeRequest('legal_issue', 'A dispute about rent.')..status = 'accepted',
    );
    Future<RunningApp> openAs(AccountStatus account) async {
      final app = await pumpApp(
        tester,
        account: account,
        overrides: server.overrides,
      );
      server.session = app.session;
      return app;
    }

    var app = await openAs(verifiedLawyer);
    await app.tapText('Accepted (1)');
    await app.tapText('New case from this request');
    expect(app.path, lawyerNewCasePath);
    await fillCase(app);
    await app.tapText('Nobody');
    await tester.pumpAndSettle();
    await app.tap(find.textContaining('(accepted request)').last);
    await tester.pumpAndSettle();
    await app.tapText('Save Case');
    expect(server.cases, isEmpty);
    await app.tapText('Save and share');
    expect(server.cases.single.draft.requestId, '0');
    expect(app.path, lawyerCasesPath);
    for (final (text, visible) in const [
      ('For my own file.', false),
      ('The hearing went well.', true),
    ]) {
      await type(app, find.byType(TextField).last, text);
      if (!visible) await app.tapText('Notify client automatically');
      await app.tapText('Post Update');
    }

    app = await openAs(eligibleCitizen);
    await app.tapText('History');
    expect(find.textContaining('State vs Khan'), findsWidgets);
    expect(find.textContaining('The hearing went well.'), findsOneWidget);
    expect(find.textContaining('For my own file.'), findsNothing);

    app = await openAs(verifiedLawyer);
    await app.tapText('Cases');
    await chooseFromMenu(tester, 'Stop sharing');
    await app.tap(find.byType(FilledButton).last);
    expect(find.textContaining('Sharing was stopped.'), findsOneWidget);

    app = await openAs(eligibleCitizen);
    await app.tapText('History');
    expect(find.textContaining('The hearing went well.'), findsOneWidget);
    expect(
      find.textContaining('The lawyer stopped sharing this case.'),
      findsOneWidget,
    );
  });

  testWidgets('a number shows to the other person only after acceptance, and '
      'only until its owner switches it off', (tester) async {
    server.requests.add(FakeRequest('legal_issue', 'A dispute about rent.'));
    const share = 'Share my phone number with this citizen';

    Future<RunningApp> openAs(AccountStatus account) async {
      final app = await pumpApp(
        tester,
        account: account,
        overrides: server.overrides,
      );
      server.session = app.session;
      return app;
    }

    // Before acceptance neither side can share.
    var app = await openAs(eligibleCitizen);
    await app.tapText('History');
    expect(find.textContaining('A dispute about rent.'), findsOneWidget);
    await app.tap(find.byType(HaqMenu));
    expect(find.text('Cancel request'), findsOneWidget);
    expect(find.text('Share my phone number'), findsNothing);

    app = await openAs(verifiedLawyer);
    expect(find.text(share), findsNothing);
    await app.tapText('Accept');
    await app.tapText('Accepted (1)');
    expect(server.requests.single.sharing, isEmpty);
    await app.tapText(share);
    expect(server.requests.single.sharing, isEmpty);
    await app.tapText('Share');
    expect(server.requests.single.sharing, {AccountRole.lawyer});

    app = await openAs(eligibleCitizen);
    await app.tapText('History');
    expect(find.text('Call Lawyer'), findsOneWidget);
    expect(server.requests.single.sharing, {AccountRole.lawyer});

    app = await openAs(verifiedLawyer);
    await app.tapText('Accepted (1)');
    await app.tapText(share);
    app = await openAs(eligibleCitizen);
    await app.tapText('History');
    expect(find.text('Call Lawyer'), findsNothing);
    expect(
      find.text('The lawyer has not shared a phone number yet.'),
      findsOneWidget,
    );
  });

  testWidgets('an admin approves a lawyer, dismisses a report and sees both '
      'in the activity list', (tester) async {
    server
      ..applications.add(
        PendingApplication(
          id: 'a1',
          name: 'Synthetic Applicant',
          license: '2018-1123',
          council: 'Synthetic Bar Council',
          submittedAt: DateTime.now(),
        ),
      )
      ..reports.add(
        ModerationReport(
          id: 'p1',
          lawyerName: 'Adv. Synthetic Khan',
          reason: 'Fee dispute',
          status: ReportStatus.open,
          reportedAt: DateTime.now(),
        ),
      );
    final app = await pumpApp(
      tester,
      account: administrator,
      overrides: server.overrides,
    );
    expect(app.path, adminOverviewPath);
    String? pending() => tester
        .widget<HaqMetric>(
          find.byWidgetPredicate(
            (w) => w is HaqMetric && w.label == 'Pending review',
          ),
        )
        .value;
    expect(pending(), '1');
    await app.tapText('Lawyers');
    await app.tapText(server.applications.single.name!);
    await app.tapText('Bar council listing found');
    await app.tapText('Courts and city match the profile');
    await app.tapText('Approve & Publish Profile');
    await app.tap(find.byType(FilledButton).last);
    expect(server.applications, isEmpty);
    // The page closes by itself.
    expect(app.path, adminReviewPath);
    expect(find.text('No applications are waiting for review.'), findsOne);

    // The overview is up to date after going back.
    await app.back();
    expect(app.path, adminOverviewPath);
    expect(pending(), '0');

    await app.tapText('Reports');
    await app.tapText('Dismiss');
    await type(app, find.byType(TextField).last, 'No evidence was given.');
    await app.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Dismiss'),
      ),
    );
    await app.tap(find.byType(FilledButton).last);
    expect(server.reports.single.status, ReportStatus.dismissed);
    expect(find.text('Report dismissed.'), findsOneWidget);
    expect(server.audit, hasLength(2));
    expect(find.textContaining('No evidence was given.'), findsOneWidget);
    await app.back();
    expect(app.path, adminOverviewPath);
    expect(app.closed, 0);
    await app.back();
    expect(app.closed, 1);
  });
}
