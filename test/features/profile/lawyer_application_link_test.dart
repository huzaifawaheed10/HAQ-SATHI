import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/profile_button.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/settings/presentation/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../support/account_home.dart';
import '../../support/application_form.dart';
import '../../support/fake_oauth_attempt_store.dart';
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
      const CitizenHistory([], []);
}

/// Saves the name in the profile and makes the account an applicant, as the
/// server does.
final class _SavingApplications extends FakeApplications {
  _SavingApplications(this.profiles, this.auth);
  final FakeProfiles profiles;
  final FakeCitizenSession auth;

  @override
  Future<void> submit(
    String userId,
    ApplicationEntries entries, {
    String? before,
  }) async {
    await super.submit(userId, entries, before: before);
    profiles.first = CitizenProfile(displayName: entries.fullName);
    auth.status = citizenWith(LawyerApplicationStatus.pending);
    current = pendingApplication();
  }
}

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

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
    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(find.byType(ProfileButton));
    await tap(find.text('More settings', skipOffstage: false));
    expect(find.text('Pending review'), findsOneWidget);
    await tap(find.text('Lawyer application'));

    expect(find.text('Settings'), findsNothing);
    expect(find.text('Pending review'), findsOneWidget);
    expect(find.text('2 Jan 2099'), findsOneWidget);
    expect(
      find.text('Your application is pending administrator review.'),
      findsOneWidget,
    );
    // Back returns to Settings, the screen the link is on.
    expect(find.byType(SettingsScreen), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Lawyer application').hitTestable(), findsOneWidget);
    expect(apps.submissions, 0);
  });

  testWidgets('My Profile shows the name that the application saved', (
    tester,
  ) async {
    final profiles = FakeProfiles();
    final apps = _SavingApplications(profiles, auth)..city = 'Peshawar';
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
    await tester.enterText(applicationField('Full name'), 'Newly Typed');
    await fillInApplication(tester);
    await tester.ensureVisible(find.text('Submit application'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(apps.submissions, 1);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text(isolated('Newly Typed')), findsOneWidget);
  });
}
