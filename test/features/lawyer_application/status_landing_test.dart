import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../support/account_home.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import 'lawyer_application_status_screen_test.dart'
    show citizenWith, pendingApplication, rejectedApplication;
import 'lawyer_application_test.dart' show FakeApplications;

/// No requests, so a verified lawyer's landing opens without a backend.
final class _NoWork implements LawyerWorkRepository {
  @override
  SupabaseClient get client => throw UnimplementedError('Not used in tests');

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(
    String owner, {
    required bool cases,
  }) async => const [];
}

void main() {
  late FakeCitizenSession auth;
  late FakeApplications apps;
  setUp(() {
    auth = FakeCitizenSession();
    apps = FakeApplications();
  });
  tearDown(() => auth.events.close());

  String location(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(HaqSathiApp)))
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path;

  /// Starts the whole app with a saved session, as opening it on the phone
  /// does, so the router picks the first screen.
  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...signedInOverrides(auth),
          ...landingOverrides(),
          lawyerApplicationRepositoryProvider.overrideWithValue(apps),
          lawyerWorkRepositoryProvider.overrideWithValue(_NoWork()),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a pending application lands on its status', (tester) async {
    auth.status = citizenWith(LawyerApplicationStatus.pending);
    apps.current = pendingApplication();
    await launch(tester);

    expect(location(tester), lawyerApplicationStatusPath);
    expect(find.text('Pending review'), findsOneWidget);
    expect(find.text('2 Jan 2099'), findsOneWidget);
    // It is the home screen, so there is nothing to go back to.
    expect(find.byTooltip('Back'), findsNothing);
    // Still a citizen: the Lawyers tab opens Find a lawyer.
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Lawyers'),
      ),
    );
    await tester.pumpAndSettle();
    expect(location(tester), lawyerDirectoryPath);
    expect(apps.submissions, 0);
  });

  testWidgets('a rejected application lands on its status', (tester) async {
    auth.status = citizenWith(LawyerApplicationStatus.rejected);
    apps.current = rejectedApplication('Synthetic: the license is unclear.');
    await launch(tester);

    expect(location(tester), lawyerApplicationStatusPath);
    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('Synthetic: the license is unclear.'), findsOneWidget);
    expect(find.text('Correct your details'), findsOneWidget);
    expect(apps.submissions, 0);
  });

  testWidgets('a citizen with no application lands on Find a lawyer', (
    tester,
  ) async {
    auth.status = citizenWith(null);
    await launch(tester);

    expect(location(tester), lawyerDirectoryPath);
    expect(find.text('Find a lawyer'), findsWidgets);
    expect(find.text('Lawyer application'), findsNothing);
  });

  testWidgets('a verified lawyer still lands on Requests', (tester) async {
    auth.status = const AccountStatus(
      role: AccountRole.lawyer,
      isActive: true,
      lawyerStatus: LawyerApplicationStatus.verified,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
    await launch(tester);

    expect(location(tester), lawyerRequestsPath);
    expect(find.text('No requests yet'), findsOneWidget);
    expect(find.text('Lawyer application'), findsNothing);
  });
}
