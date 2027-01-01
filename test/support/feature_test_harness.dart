import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:go_router/go_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_oauth_attempt_store.dart';
import 'profile_fakes.dart';

const _stubPaths = [
  lawyerCasesPath,
  lawyerRequestsPath,
  lawyerProfilePath,
  citizenHistoryPath,
  citizenProfilePath,
  lawyerDirectoryPath,
  nearbyLawyersPath,
  lawyerFiltersPath,
  citizenRightsPath,
  citizenEmergencyPath,
  adminReviewPath,
  adminOverviewPath,
  adminReportsPath,
  adminContentPath,
  adminApplicationPath,
  lawyerEarningsPath,
  lawyerNewCasePath,
  citizenRequestSentPath,
  lawyerApplicationPath,
  lawyerApplicationStatusPath,
  citizenNoticesPath,
  lawyerNoticesPath,
  settingsPath,
  blockedPeoplePath,
  privacyPolicyPath,
  termsPath,
];

/// Overrides that sign in a fake citizen. The real controller runs unchanged.
List<Override> signedInOverrides(FakeCitizenSession auth) => [
  authenticationRepositoryProvider.overrideWithValue(auth),
  accountStatusRepositoryProvider.overrideWithValue(auth),
  oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
];

/// Pumps [screen] at '/' inside a real router. Destination paths render a
/// text stub, so a test can assert navigation without the full app.
Future<void> pumpFeature(
  WidgetTester tester, {
  required Widget screen,
  required List<Override> overrides,
  Locale locale = const Locale('en'),
  bool dark = false,
  VoidCallback? window,
}) async {
  // Tall surface so long lazy lists build their lower content for finders.
  tester.view.physicalSize = const Size(1080, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  window?.call();
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => screen),
      for (final path in _stubPaths)
        GoRoute(
          path: path,
          builder: (_, state) => Scaffold(body: Text('STUB ${state.uri}')),
        ),
      GoRoute(
        path: '$lawyerDirectoryPath/:lawyerId/request',
        builder: (_, state) => Scaffold(body: Text('STUB ${state.uri}')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: dark ? AppTheme.dark : AppTheme.light,
        locale: locale,
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  // Session restore finishes on real event-loop turns, so wait for it to
  // reach a signed-in state before the test interacts with the screen.
  final container = ProviderScope.containerOf(
    tester.element(find.byType(Navigator).first),
  );
  for (var i = 0; i < 100; i++) {
    if (container.read(authenticationControllerProvider)
        is AuthenticationAuthenticated) {
      break;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await settle(tester);
}

/// How far from the left edge of [text] its [part] is drawn. Mixed reading
/// directions can draw text in another order than it is stored in.
double drawnLeft(WidgetTester tester, Finder text, String part) {
  final paragraph = tester.renderObject<RenderParagraph>(text);
  final start = paragraph.text.toPlainText().indexOf(part);
  return paragraph
      .getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + part.length),
      )
      .single
      .left;
}

/// Pumps a fixed number of frames. Loading indicators animate forever, so
/// pumpAndSettle would never return.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

/// The field that has the name [label] above it.
Finder fieldNamed(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is LabeledField && widget.label == label,
  ),
  matching: find.byType(TextField),
);

/// Taps a widget found by text. Lazy lists build only visible children, so
/// an off-screen target is scrolled to before it can be found.
Future<void> tapText(WidgetTester tester, String text) async {
  final matches = find.text(text);
  if (matches.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      matches,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  final target = matches.first;
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

/// Long enough for a menu, a dialog or a sheet to open or close.
Future<void> waitForMotion(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// Opens the three dots of the part of the page with the text [on], or the
/// first ones.
Future<void> openMenu(WidgetTester tester, {String? on}) async {
  final menus = find.byType(HaqMenu);
  final menu = on == null
      ? menus.first
      : find.descendant(
          of: find
              .ancestor(of: find.text(on), matching: find.byType(HaqSection))
              .first,
          matching: menus,
        );
  await tester.ensureVisible(menu);
  await tester.pump();
  await tester.tap(menu);
  await waitForMotion(tester);
}

/// Opens the three dots and chooses [item] behind them.
Future<void> chooseFromMenu(
  WidgetTester tester,
  String item, {
  String? on,
}) async {
  await openMenu(tester, on: on);
  await tester.tap(find.text(item));
  await waitForMotion(tester);
}
