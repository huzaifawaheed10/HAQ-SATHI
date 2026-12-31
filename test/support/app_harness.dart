import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/locale/app_locale_controller.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/app/widgets/profile_button.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleState, SizedBox;

import 'app_actions.dart' as app_actions;
import 'design_frames.dart';
import 'feature_test_harness.dart';
import 'profile_fakes.dart';

/// The whole app with its real router, for tests that go from screen to
/// screen. Every repository is a fake; nothing reaches a backend.
final class RunningApp {
  RunningApp._(this.tester, this.session);
  final WidgetTester tester;
  final FakeCitizenSession session;

  /// How often the app asked Android to close it.
  int closed = 0;

  /// Whether the phone passes Back on to the app. From Android 16 on it does
  /// so only when the app asked for it, and otherwise closes the app itself.
  bool? getsBack;

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(HaqSathiApp)));

  GoRouter get router => container.read(appRouterProvider);

  /// The path of the screen on top, also when it was opened over another.
  String get path => router.state.uri.path;

  /// Opens [location] the way a bottom tab does.
  Future<void> go(String location) async {
    router.go(location);
    await _finish();
  }

  /// Presses the Back button of the phone.
  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await _finish();
  }

  /// Leaves for another app and comes back.
  Future<void> leaveAndReturn() async {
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
    await _finish();
  }

  /// Lets [time] pass, and what it started finish.
  Future<void> wait(Duration time) async {
    await tester.pump(time);
    await _finish();
  }

  Future<void> tap(Finder target) async {
    await tester.ensureVisible(target.first);
    await tester.pump();
    await tester.tap(target.first);
    await _finish();
  }

  Future<void> tapText(String text) => tap(find.text(text));

  /// Taps the [words] of a link inside a sentence.
  Future<void> tapLink(String words) async {
    await app_actions.tapLink(tester, words);
    await _finish();
  }

  /// Opens the menu behind the three dots, then [entry].
  Future<void> tapMenu(String entry) async {
    await tap(find.byType(HaqMenu));
    await tapText(entry);
  }

  /// From History over My Profile to the settings of a citizen.
  Future<void> openSettings() async {
    await tap(find.byType(ProfileButton));
    await tapText('More settings');
  }

  /// Changes the language as the settings do.
  Future<void> chooseLanguage(String code) async {
    container.read(appLocaleProvider.notifier).select(code);
    await _finish();
  }

  /// A page or dialog that closes leaves the tree after its animation.
  Future<void> _finish() async {
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
  }
}

/// Starts the app signed in as [account] and waits for its first screen.
/// [overrides] replace the data of [appData].
Future<RunningApp> pumpApp(
  WidgetTester tester, {
  AccountStatus account = eligibleCitizen,
  List<Override> overrides = const [],
  bool signedIn = true,
  Object? accountError,
}) async {
  // Ends an app that this test started before.
  await tester.pumpWidget(const SizedBox());
  // Tall, so that long lists build their lower content for the finders.
  tester.view.physicalSize = const Size(1080, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final session = FakeCitizenSession()
    ..status = account
    ..statusError = accountError
    ..signedIn = signedIn;
  addTearDown(session.events.close);
  final app = RunningApp._(tester, session);
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'SystemNavigator.pop') app.closed++;
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
        app.getsBack = call.arguments as bool;
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  // As on the phone. Without it Flutter does not tell the phone about Back.
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...signedInOverrides(session),
        ...appData(replacedBy: overrides),
      ],
      child: const HaqSathiApp(),
    ),
  );
  for (var i = 0; signedIn && i < 100; i++) {
    final account = app.container.read(accountResolutionProvider);
    if (account is AccountReady ||
        (accountError != null && account is AccountResolutionError)) {
      break;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await app._finish();
  return app;
}
