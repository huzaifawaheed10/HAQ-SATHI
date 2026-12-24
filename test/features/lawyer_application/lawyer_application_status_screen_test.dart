import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/lawyer_application/presentation/lawyer_application_status_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/account_home.dart';
import '../../support/fake_oauth_attempt_store.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import 'lawyer_application_test.dart' show FakeApplications;

AccountStatus citizenWith(LawyerApplicationStatus? status) => AccountStatus(
  role: AccountRole.citizen,
  isActive: true,
  lawyerStatus: status,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

// Midday UTC, so the shown date is the same in every time zone.
final _submitted = DateTime.utc(2099, 1, 2, 12);

LawyerApplication pendingApplication() => LawyerApplication(
  status: ApplicationStatus.pending,
  license: 'SYNTHETIC-LICENSE-1',
  barCouncil: 'SYNTHETIC BAR',
  submittedAt: _submitted,
);

LawyerApplication rejectedApplication(String reason, {DateTime? reviewedAt}) =>
    LawyerApplication(
      status: ApplicationStatus.rejected,
      license: 'SYNTHETIC-LICENSE-1',
      barCouncil: 'SYNTHETIC BAR',
      rejectionReason: reason,
      submittedAt: _submitted,
      reviewedAt: reviewedAt,
    );

void main() {
  late FakeCitizenSession auth;
  late FakeApplications apps;
  setUp(() {
    auth = FakeCitizenSession();
    apps = FakeApplications();
  });
  tearDown(() => auth.events.close());

  Future<void> open(WidgetTester tester) => pumpFeature(
    tester,
    screen: const LawyerApplicationStatusScreen(),
    overrides: [
      ...signedInOverrides(auth),
      lawyerApplicationRepositoryProvider.overrideWithValue(apps),
    ],
  );

  testWidgets('no application: shows that and opens the form', (tester) async {
    await open(tester);

    expect(find.text('Lawyer application'), findsOneWidget);
    expect(find.text('Not applied yet'), findsOneWidget);
    expect(
      find.textContaining('Submit your full name, license number'),
      findsOneWidget,
    );
    expect(find.text('Submitted'), findsNothing);
    expect(find.text('Current account: Citizen'), findsOneWidget);
    await tapText(tester, 'Start your application');
    expect(find.text('STUB $lawyerApplicationPath'), findsOneWidget);
    expect(apps.submissions, 0);
  });

  testWidgets('pending: shows the status and date, with nothing to change', (
    tester,
  ) async {
    auth.status = citizenWith(LawyerApplicationStatus.pending);
    apps.current = pendingApplication();
    await open(tester);

    expect(find.text('Pending review'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('2 Jan 2099'), findsOneWidget);
    // Not reviewed yet: the server sends no review date, so none is shown.
    expect(find.text('Reviewed'), findsNothing);
    expect(
      find.text('Your application is pending administrator review.'),
      findsOneWidget,
    );
    expect(find.text('Reason for rejection'), findsNothing);
    // A pending application cannot be resubmitted, so there is no button.
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(TextFormField), findsNothing);
    expect(apps.submissions, 0);
  });

  testWidgets('rejected: shows the reason and opens the form to correct it', (
    tester,
  ) async {
    auth.status = citizenWith(LawyerApplicationStatus.rejected);
    apps.current = rejectedApplication('Synthetic: the license is unclear.');
    await open(tester);

    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('2 Jan 2099'), findsOneWidget);
    // This response has an empty review date, so no review row is shown.
    expect(find.text('Reviewed'), findsNothing);
    expect(find.text('Reason for rejection'), findsOneWidget);
    expect(find.text('Synthetic: the license is unclear.'), findsOneWidget);
    expect(
      find.textContaining('Correct your details before resubmitting'),
      findsOneWidget,
    );
    await tapText(tester, 'Correct your details');
    expect(find.text('STUB $lawyerApplicationPath'), findsOneWidget);
    expect(apps.submissions, 0);
  });

  testWidgets('the review date shows when the server sends one', (
    tester,
  ) async {
    auth.status = citizenWith(LawyerApplicationStatus.rejected);
    apps.current = rejectedApplication(
      'Synthetic: the license is unclear.',
      // Midday UTC, so the shown date is the same in every time zone.
      reviewedAt: DateTime.utc(2099, 1, 5, 12),
    );
    await open(tester);

    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('2 Jan 2099'), findsOneWidget);
    expect(find.text('Reviewed'), findsOneWidget);
    expect(find.text('5 Jan 2099'), findsOneWidget);
    // The review row comes after the submission row.
    expect(
      tester.getTopLeft(find.text('Reviewed')).dy,
      greaterThan(tester.getTopLeft(find.text('Submitted')).dy),
    );
  });

  testWidgets('a failed read offers a retry without private detail', (
    tester,
  ) async {
    auth.status = citizenWith(LawyerApplicationStatus.pending);
    apps.current = pendingApplication();
    apps.failLoad = true;
    await open(tester);

    expect(
      find.textContaining('could not load your application'),
      findsOneWidget,
    );
    expect(find.textContaining('private'), findsNothing);
    apps.failLoad = false;
    await tapText(tester, 'Try again');
    expect(find.text('Pending review'), findsOneWidget);
  });

  testWidgets(
    'a rejected applicant lands on the status in narrow Urdu dark mode',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('ur')];
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearLocalesTestValue();
        tester.platformDispatcher.clearPlatformBrightnessTestValue();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      auth.status = citizenWith(LawyerApplicationStatus.rejected);
      apps.current = rejectedApplication(
        'Synthetic: the license is unclear.',
        reviewedAt: DateTime.utc(2099, 1, 5, 12),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authenticationRepositoryProvider.overrideWithValue(auth),
            accountStatusRepositoryProvider.overrideWithValue(auth),
            ...landingOverrides(),
            oauthAttemptStoreProvider.overrideWithValue(
              FakeOAuthAttemptStore(),
            ),
            lawyerApplicationRepositoryProvider.overrideWithValue(apps),
          ],
          child: const HaqSathiApp(),
        ),
      );
      await tester.pumpAndSettle();
      // The real router opens the status as this applicant's home screen.
      expect(
        ProviderScope.containerOf(tester.element(find.byType(HaqSathiApp)))
            .read(appRouterProvider)
            .routerDelegate
            .currentConfiguration
            .uri
            .path,
        lawyerApplicationStatusPath,
      );

      final chip = find.text('مسترد');
      expect(find.text('جائزے کی تاریخ'), findsOneWidget);
      expect(chip, findsOneWidget);
      expect(Directionality.of(tester.element(chip)), TextDirection.rtl);
      expect(Theme.of(tester.element(chip)).brightness, Brightness.dark);
      // English reason text keeps its own direction in the Urdu screen.
      expect(
        tester
            .widget<Text>(find.text('Synthetic: the license is unclear.'))
            .textDirection,
        TextDirection.ltr,
      );
      await tester.scrollUntilVisible(
        find.text('اپنی معلومات درست کریں'),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
