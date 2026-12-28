import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_directory_screen.dart';

import 'support/fake_oauth_attempt_store.dart';
import 'support/account_home.dart';

class _SignedOutAuth implements AuthenticationRepository {
  @override
  Stream<AuthenticationEvent> get changes => const Stream.empty();
  @override
  Future<AuthenticationIdentity?> restoreSession() async => null;
  @override
  Future<void> signOut() async {}
  @override
  Future<void> startSignIn(AuthenticationProvider provider) async {}
}

class _SignedInAuth extends _SignedOutAuth {
  @override
  Future<AuthenticationIdentity?> restoreSession() async =>
      const AuthenticationIdentity('synthetic-user');
}

class _AccountRepository implements AccountStatusRepository {
  int calls = 0;
  @override
  Future<AccountStatus> getMyAccountStatus() async {
    calls++;
    return const AccountStatus(
      role: AccountRole.citizen,
      isActive: true,
      lawyerStatus: null,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
  }
}

void main() {
  testWidgets('app shell displays the localized brand title', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(_SignedOutAuth()),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HaqSathi'), findsOneWidget);
  });

  testWidgets('resuming rechecks account status with the existing router', (
    tester,
  ) async {
    final accounts = _AccountRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(_SignedInAuth()),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          accountStatusRepositoryProvider.overrideWithValue(accounts),
          ...landingOverrides(),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(accounts.calls, 1);
    // Use the order Flutter emits when going to the background and back.
    // Flutter's lifecycle listener rejects any other transition.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(accounts.calls, 2);
    // The screen that was open is still there.
    expect(find.byType(LawyerDirectoryScreen), findsOneWidget);
  });

  testWidgets('resuming keeps the screen in use while it rechecks', (
    tester,
  ) async {
    final accounts = _AccountRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(_SignedInAuth()),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          accountStatusRepositoryProvider.overrideWithValue(accounts),
          ...landingOverrides(),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    final router = ProviderScope.containerOf(
      tester.element(find.byType(HaqSathiApp)),
    ).read(appRouterProvider);
    String path() => router.routerDelegate.currentConfiguration.uri.path;
    expect(path(), lawyerDirectoryPath);
    router.go(citizenProfilePath);
    await tester.pumpAndSettle();
    expect(path(), citizenProfilePath);
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(accounts.calls, 2);
    expect(path(), citizenProfilePath);
    expect(find.text('Profile & Settings'), findsWidgets);
  });
}
