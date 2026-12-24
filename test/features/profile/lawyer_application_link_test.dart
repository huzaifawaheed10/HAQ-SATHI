import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/profile/presentation/citizen_profile_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../support/account_home.dart';
import '../../support/fake_oauth_attempt_store.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import '../lawyer_application/lawyer_application_status_screen_test.dart'
    show citizenWith, pendingApplication;
import '../lawyer_application/lawyer_application_test.dart'
    show FakeApplications;

/// An empty history, so the History tab opens without a backend.
final class _NoHistory implements CitizenHistoryRepository {
  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<CitizenHistory> load(String owner) async =>
      const CitizenHistory([], [], []);
}

/// Saves the name in the profile and makes the account an applicant, as the
/// server does.
final class _SavingApplications extends FakeApplications {
  _SavingApplications(this.profiles, this.auth);
  final FakeProfiles profiles;
  final FakeCitizenSession auth;

  @override
  Future<void> submit(
    String userId, {
    required String fullName,
    required String license,
    required String barCouncil,
  }) async {
    await super.submit(
      userId,
      fullName: fullName,
      license: license,
      barCouncil: barCouncil,
    );
    profiles.first = CitizenProfile(displayName: fullName);
    auth.status = citizenWith(LawyerApplicationStatus.pending);
    current = pendingApplication();
  }
}

AccountStatus _account({
  AccountRole role = AccountRole.citizen,
  LawyerApplicationStatus? lawyer,
  bool active = true,
}) => AccountStatus(
  role: role,
  isActive: active,
  lawyerStatus: lawyer,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  Future<void> openProfile(WidgetTester tester, AccountStatus status) async {
    auth.status = status;
    await pumpFeature(
      tester,
      screen: const CitizenProfileScreen(),
      overrides: [
        ...signedInOverrides(auth),
        citizenProfileRepositoryProvider.overrideWithValue(FakeProfiles()),
      ],
    );
    // The account must have resolved, so a hidden link is a real decision.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Navigator).first),
    );
    expect(container.read(accountResolutionProvider), isA<AccountReady>());
  }

  for (final (status, label) in [
    (null, 'Not applied yet'),
    (LawyerApplicationStatus.pending, 'Pending review'),
    (LawyerApplicationStatus.rejected, 'Rejected'),
  ]) {
    testWidgets('a citizen with "$label" sees the link to the status', (
      tester,
    ) async {
      await openProfile(tester, citizenWith(status));

      await tester.scrollUntilVisible(
        find.text('Lawyer application'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(label), findsOneWidget);
      // One button for screen readers that holds only the link's own text,
      // not the storage note below it.
      expect(
        tester.getSemantics(find.text('Lawyer application')),
        isSemantics(
          label: 'Lawyer application\n$label',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await tapText(tester, 'Lawyer application');
      expect(find.text('STUB $lawyerApplicationStatusPath'), findsOneWidget);
    });
  }

  for (final (name, status) in [
    (
      'verified lawyer',
      _account(
        role: AccountRole.lawyer,
        lawyer: LawyerApplicationStatus.verified,
      ),
    ),
    (
      'suspended lawyer',
      _account(
        role: AccountRole.lawyer,
        lawyer: LawyerApplicationStatus.suspended,
      ),
    ),
    ('admin', _account(role: AccountRole.admin)),
    ('inactive citizen', _account(active: false)),
  ]) {
    testWidgets('a $name does not see the link', (tester) async {
      await openProfile(tester, status);

      expect(
        find.text('Lawyer application', skipOffstage: false),
        findsNothing,
      );
      expect(find.text('Not applied yet', skipOffstage: false), findsNothing);
    });
  }

  testWidgets('History, My Profile, then the link opens the pending status', (
    tester,
  ) async {
    auth.status = citizenWith(LawyerApplicationStatus.pending);
    final apps = FakeApplications()..current = pendingApplication();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          ...landingOverrides(),
          citizenHistoryRepositoryProvider.overrideWithValue(_NoHistory()),
          lawyerApplicationRepositoryProvider.overrideWithValue(apps),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('History'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'My Profile'));
    await tester.pumpAndSettle();
    final link = find.text('Lawyer application');
    await tester.scrollUntilVisible(
      link,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Pending review'), findsOneWidget);
    // Fully on screen, not just at the edge above the bottom bar.
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.text('Profile & Settings'), findsNothing);
    expect(find.text('Pending review'), findsOneWidget);
    expect(find.text('2 Jan 2099'), findsOneWidget);
    expect(
      find.text('Your application is pending administrator review.'),
      findsOneWidget,
    );
    // Back returns to Profile & Settings, the screen the link is on.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsWidgets);
    expect(apps.submissions, 0);
  });

  testWidgets('My Profile shows the name that the application saved', (
    tester,
  ) async {
    final profiles = FakeProfiles();
    final apps = _SavingApplications(profiles, auth);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          ...landingOverrides(profiles: profiles),
          citizenHistoryRepositoryProvider.overrideWithValue(_NoHistory()),
          lawyerApplicationRepositoryProvider.overrideWithValue(apps),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Navigator).first);
    final router = ProviderScope.containerOf(context).read(appRouterProvider);
    router.go(citizenProfilePath);
    await tester.pumpAndSettle();
    unawaited(router.push(lawyerApplicationPath));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Newly Typed');
    await tester.enterText(find.byType(TextFormField).at(1), 'TEST-123');
    await tester.enterText(find.byType(TextFormField).at(2), 'Test Council');
    await tester.ensureVisible(find.text('Submit application'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(apps.submissions, 1);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Newly Typed'), findsOneWidget);
  });
}
