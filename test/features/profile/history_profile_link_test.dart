import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../support/account_home.dart';
import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';

/// An empty history, so the History tab opens without a backend.
final class _NoHistory implements CitizenHistoryRepository {
  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<CitizenHistory> load(String owner) async =>
      const CitizenHistory([], [], []);
}

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          ...landingOverrides(),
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
    'History opens Profile & Settings from its header and keeps the tab',
    (tester) async {
      await start(tester);
      expect(location(tester), lawyerDirectoryPath);
      await tester.tap(tab('History'));
      await tester.pumpAndSettle();
      expect(location(tester), citizenHistoryPath);
      expect(find.text('History & Case'), findsWidgets);
      expect(selectedTab(tester), 3);

      final link = find.widgetWithText(TextButton, 'My Profile');
      expect(link, findsOneWidget);
      expect(tester.getSize(link).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
      // Profile is pushed over History, so the visible screen is checked
      // rather than the router's base location.
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.text('Profile & Settings'), findsWidgets);
      expect(find.text('History & Case'), findsNothing);
      expect(selectedTab(tester), 3);
      await tester.scrollUntilVisible(
        find.text('Sign out'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Sign out'), findsOneWidget);

      // Back returns to History, the screen Profile was opened from.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('History & Case'), findsWidgets);
      expect(find.text('Profile & Settings'), findsNothing);
      expect(location(tester), citizenHistoryPath);
    },
  );

  testWidgets('the Profile link reads in narrow Urdu without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localesTestValue = const [Locale('ur')];
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearLocalesTestValue();
    });
    await start(tester);
    await tester.tap(tab('تاریخچہ'));
    await tester.pumpAndSettle();
    final link = find.widgetWithText(TextButton, 'میرا پروفائل');
    expect(link, findsOneWidget);
    expect(Directionality.of(tester.element(link)), TextDirection.rtl);
    expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('پروفائل اور ترتیبات'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
