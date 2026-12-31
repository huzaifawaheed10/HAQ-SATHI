import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/profile_button.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../support/account_home.dart';
import '../../support/app_actions.dart';
import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';

/// An empty history, so the History tab opens without a backend.
final class _NoHistory implements CitizenHistoryRepository {
  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<CitizenHistory> load(String owner) async =>
      const CitizenHistory([], []);
}

void main() {
  late FakeCitizenSession auth;
  late FakeProfiles profiles;
  setUp(() {
    auth = FakeCitizenSession();
    profiles = FakeProfiles();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          ...landingOverrides(profiles: profiles),
          citizenHistoryRepositoryProvider.overrideWithValue(_NoHistory()),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String location(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(HaqSathiApp)))
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path;

  int? selectedTab(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  Finder tab(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

  testWidgets(
    'the profile button on History opens My Profile, and Back returns',
    (tester) async {
      await start(tester);
      expect(location(tester), lawyerDirectoryPath);
      await tester.tap(tab('History'));
      await tester.pumpAndSettle();
      expect(location(tester), citizenHistoryPath);
      expect(find.text('My Cases & History'), findsOneWidget);
      expect(selectedTab(tester), 3);

      final link = find.byType(ProfileButton);
      expect(link, findsOneWidget);
      expect(find.bySemanticsLabel('My Profile'), findsOneWidget);
      final medal = tester.getRect(find.byKey(ProfileButton.medal));
      // It ends where the page below ends.
      expect(
        medal.right,
        moreOrLessEquals(
          tester.getRect(find.byType(HaqSection).first).right,
          epsilon: 3,
        ),
      );
      // Profile is pushed over History, so the visible screen is checked
      // rather than the router's base location.
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('My Cases & History'), findsNothing);
      // My Profile belongs to no tab.
      expect(
        NavigationBarTheme.of(tester.element(find.byType(NavigationBar)))
            .indicatorColor,
        Colors.transparent,
      );

      // Back returns to History, the screen Profile was opened from.
      await phoneBack(tester);
      expect(find.text('My Cases & History'), findsOneWidget);
      expect(find.text('My Profile'), findsNothing);
      expect(location(tester), citizenHistoryPath);
    },
  );

  testWidgets('without a name the button says where it leads, in narrow Urdu '
      'too', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localesTestValue = const [Locale('ur')];
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearLocalesTestValue();
    });
    profiles.first = const CitizenProfile();
    await start(tester);
    await tester.tap(tab('تاریخچہ'));
    await tester.pumpAndSettle();
    final link = find.byType(ProfileButton);
    expect(link, findsOneWidget);
    expect(find.bySemanticsLabel('میرا پروفائل'), findsOneWidget);
    expect(Directionality.of(tester.element(link)), TextDirection.rtl);
    expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('میرا پروفائل'), findsOneWidget);
    expect(find.byTooltip('مزید'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
