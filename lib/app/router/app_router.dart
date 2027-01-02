import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/platform/phone_dialog_gate.dart';
import '../connectivity/connectivity_status.dart';
import '../../features/account/domain/account_status.dart';
import '../../features/account/presentation/account_resolution_controller.dart';
import '../../features/account/presentation/account_screen.dart';
import '../../features/account/presentation/consent_screen.dart';
import '../../features/auth/presentation/authentication_controller.dart';
import '../../features/auth/presentation/authentication_screen.dart';
import '../../features/profile/presentation/about_you_screen.dart';
import '../../features/profile/presentation/citizen_profile_screen.dart';
import '../../features/lawyer_profile/presentation/lawyer_profile_screen.dart';
import '../../features/lawyer_profile/presentation/lawyer_work_screen.dart';
import '../../features/profile/presentation/citizen_history_screen.dart';
import '../../features/lawyer_application/presentation/lawyer_application_screen.dart';
import '../../features/lawyer_application/presentation/lawyer_application_status_screen.dart';
import '../../features/admin/presentation/admin_review_screen.dart';
import '../../features/discovery/presentation/lawyer_directory_screen.dart';
import '../../features/discovery/presentation/lawyer_filters_screen.dart';
import '../../features/discovery/presentation/nearby_lawyers_screen.dart';
import '../../features/discovery/presentation/lawyer_portfolio_screen.dart';
import '../../features/discovery/presentation/report_lawyer_screen.dart';
import '../../features/discovery/presentation/consultation_request_screen.dart';
import '../../features/discovery/presentation/request_sent_screen.dart';
import '../../features/rights/presentation/ask_rights_screen.dart';
import '../../features/emergency/presentation/emergency_guide_screen.dart';
import '../../features/admin/presentation/admin_application_screen.dart';
import '../../features/admin/presentation/admin_content_screen.dart';
import '../../features/admin/presentation/admin_overview_screen.dart';
import '../../features/admin/presentation/admin_reports_screen.dart';
import '../../features/earnings/presentation/earnings_screen.dart';
import '../../features/cases/presentation/new_case_screen.dart';
import '../../features/notices/presentation/notices_screen.dart';
import '../widgets/entry_header.dart';
import '../../features/legal/presentation/privacy_policy_screen.dart';
import '../../features/legal/presentation/terms_screen.dart';
import 'keyboard_observer.dart';
import 'route_access.dart';
import 'visited_screens.dart';
import '../../features/safety/presentation/blocked_people_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';

bool _restricted(AccountStatus account) =>
    !account.isActive ||
    (account.role == AccountRole.lawyer &&
        account.lawyerStatus != LawyerApplicationStatus.verified);

final appRouterProvider = Provider<GoRouter>((ref) {
  final dialogGate = ref.read(phoneDialogGateProvider);
  dialogGate.onRelease = () => scheduleMicrotask(() {
    if (ref.mounted) {
      ref.read(accountResolutionProvider.notifier).refreshCurrentAccount();
    }
  });
  final refresh = ValueNotifier<int>(0);
  // The page a guest was asked to sign in for.
  String? wanted;
  // Something held the person on the account page: a suspension, a switched-off
  // account or a check that failed.
  var held = false;
  // Somebody was signed in the last time the account was known.
  var wasSignedIn = false;
  GoRouter? current;
  ref.listen(accountResolutionProvider, (_, next) {
    if (next is AccountReady) {
      wasSignedIn = true;
    } else if (next is AccountSignedOut && wasSignedIn) {
      wasSignedIn = false;
      wanted = null;
      // Leave a page that needs an account before the router checks it again:
      // it was on screen at sign-out, and no guest asked for it.
      final shown = current?.routerDelegate.currentConfiguration.uri.path;
      final target = shown == null
          ? null
          : entryRedirect(
              shown,
              next,
              ref.read(authenticationControllerProvider),
            );
      if (target != null) current!.go(target);
    }
    // Sign up that was opened over another page, as a guest does with the
    // profile button, gives way to the first page of the account.
    final pages = current?.routerDelegate.currentConfiguration;
    if (next is! AccountSignedOut &&
        pages != null &&
        pages.isNotEmpty &&
        pages.uri.path != '/auth' &&
        current!.state.uri.path.startsWith('/auth')) {
      current.go('/auth');
    }
    refresh.value++;
  });
  final lifecycle = _AccountResumeObserver(() {
    if (!dialogGate.pending) {
      // Recheck the account on return without leaving the screen in use.
      ref.read(accountResolutionProvider.notifier).refreshCurrentAccount();
    }
  });
  WidgetsBinding.instance.addObserver(lifecycle);
  final router = GoRouter(
    observers: [KeyboardObserver()],
    refreshListenable: refresh,
    redirect: (context, state) {
      final resolution = ref.read(accountResolutionProvider);
      final auth = ref.read(authenticationControllerProvider);
      final path = state.uri.path;
      var target = entryRedirect(path, resolution, auth);
      // Once nothing holds them there, the account page gives way to the
      // account's first screen.
      if (resolution is AccountResolutionError ||
          (resolution is AccountReady && _restricted(resolution.account))) {
        held = true;
      } else if (held && resolution is AccountReady) {
        held = false;
        if (path == '/account') {
          target = entryRedirect('/', resolution, auth);
        }
      }
      if (resolution is AccountSignedOut &&
          target == '/auth' &&
          (path == citizenHistoryPath ||
              path.startsWith(lawyerDirectoryPath))) {
        wanted = state.uri.toString();
      }
      // After sign-in, the first screen gives way to the page that was wanted.
      final landing = target ?? path;
      if (wanted != null &&
          resolution is AccountReady &&
          citizenProfileOwner(resolution, auth) != null &&
          (landing == lawyerDirectoryPath ||
              landing == lawyerApplicationStatusPath)) {
        final page = wanted!;
        wanted = null;
        if (entryRedirect(Uri.parse(page).path, resolution, auth) == null) {
          return page;
        }
      }
      return target;
    },
    routes: [
      GoRoute(
        path: citizenHistoryPath,
        builder: (_, _) => const CitizenHistoryScreen(),
      ),
      GoRoute(
        path: lawyerRequestsPath,
        builder: (_, _) => const LawyerWorkScreen(cases: false),
      ),
      GoRoute(
        path: lawyerCasesPath,
        builder: (_, _) => const LawyerWorkScreen(cases: true),
      ),
      GoRoute(
        path: lawyerProfilePath,
        builder: (_, state) => LawyerProfileScreen(
          focusPhone: state.uri.queryParameters['field'] == 'phone',
        ),
      ),
      GoRoute(
        path: adminReviewPath,
        builder: (_, _) => const AdminReviewScreen(),
      ),
      GoRoute(
        path: privacyPolicyPath,
        builder: (_, _) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: blockedPeoplePath,
        builder: (_, _) => const BlockedPeopleScreen(),
      ),
      GoRoute(path: termsPath, builder: (_, _) => const TermsScreen()),
      GoRoute(path: settingsPath, builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: citizenRightsPath,
        builder: (_, _) => const AskRightsScreen(),
      ),
      GoRoute(
        path: citizenEmergencyPath,
        builder: (_, _) => const EmergencyGuideScreen(),
      ),
      GoRoute(
        path: citizenRequestSentPath,
        builder: (_, state) => RequestSentScreen(
          lawyerName: state.uri.queryParameters['lawyer'],
          purpose: state.uri.queryParameters['purpose'],
          sharesPhone: state.uri.queryParameters['phone'] == '1',
        ),
      ),
      GoRoute(
        path: lawyerEarningsPath,
        builder: (_, _) => const EarningsScreen(),
      ),
      GoRoute(
        path: lawyerNewCasePath,
        builder: (_, state) =>
            NewCaseScreen(requestId: state.uri.queryParameters['request']),
      ),
      GoRoute(
        path: citizenNoticesPath,
        builder: (_, _) => const NoticesScreen(lawyer: false),
      ),
      GoRoute(
        path: lawyerNoticesPath,
        builder: (_, _) => const NoticesScreen(lawyer: true),
      ),
      GoRoute(
        path: adminOverviewPath,
        builder: (_, _) => const AdminOverviewScreen(),
      ),
      GoRoute(
        path: adminReportsPath,
        builder: (_, _) => const AdminReportsScreen(),
      ),
      GoRoute(
        path: adminContentPath,
        builder: (_, _) => const AdminContentScreen(),
      ),
      GoRoute(
        path: adminApplicationPath,
        builder: (_, state) =>
            AdminApplicationScreen(id: state.uri.queryParameters['id'] ?? ''),
      ),
      GoRoute(path: '/', builder: (context, _) => const AppStartScreen()),
      GoRoute(
        path: '/auth',
        builder: (context, _) => const AuthenticationScreen(),
      ),
      GoRoute(
        path: forgotPasswordPath,
        builder: (_, state) => ForgotPasswordScreen(
          email: switch (state.extra) {
            final String email => email,
            _ => '',
          },
        ),
      ),
      GoRoute(path: aboutYouPath, builder: (_, _) => const AboutYouScreen()),
      GoRoute(path: '/account', builder: (context, _) => const AccountScreen()),
      GoRoute(path: '/consent', builder: (context, _) => const ConsentScreen()),
      GoRoute(
        path: lawyerDirectoryPath,
        builder: (_, _) => const LawyerDirectoryScreen(),
        routes: [
          GoRoute(
            path: ':lawyerId',
            builder: (_, state) => LawyerPortfolioScreen(
              lawyerId: state.pathParameters['lawyerId']!,
            ),
            routes: [
              GoRoute(
                path: 'request',
                builder: (_, state) => ConsultationRequestScreen(
                  lawyerId: state.pathParameters['lawyerId']!,
                  lawyerName: state.uri.queryParameters['lawyer'],
                ),
              ),
              GoRoute(
                path: 'report',
                builder: (_, state) => ReportLawyerScreen(
                  lawyerId: state.pathParameters['lawyerId']!,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: nearbyLawyersPath,
        builder: (_, _) => const NearbyLawyersScreen(),
      ),
      GoRoute(
        path: lawyerFiltersPath,
        builder: (_, _) => const LawyerFiltersScreen(),
      ),
      GoRoute(
        path: lawyerApplicationPath,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const LawyerApplicationScreen(),
        ),
      ),
      GoRoute(
        // Opened from Profile & Settings, so it opens the same way.
        path: lawyerApplicationStatusPath,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: const LawyerApplicationStatusScreen(),
        ),
      ),
      GoRoute(
        path: citizenProfilePath,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: CitizenProfileScreen(
            focusPhone: state.uri.queryParameters['field'] == 'phone',
          ),
        ),
      ),
    ],
  );

  // An account that could not be checked is checked again once the phone has a
  // connection. The page that said so then gives way.
  ref.listen(onlineStatusProvider, (_, next) {
    if (next.value == true &&
        ref.read(accountResolutionProvider) is AccountResolutionError) {
      ref.read(accountResolutionProvider.notifier).retry();
    }
  });

  // Screens opened over another one do not change this location.
  void rememberScreen() {
    final location = router.routerDelegate.currentConfiguration.uri;
    ref
        .read(visitedScreensProvider)
        .opened(
          location.toString(),
          isHome:
              location.path ==
              homePath(
                ref.read(accountResolutionProvider),
                ref.read(authenticationControllerProvider),
              ),
        );
  }

  router.routerDelegate.addListener(rememberScreen);

  ref.onDispose(() {
    router.routerDelegate.removeListener(rememberScreen);
    dialogGate.onRelease = null;
    WidgetsBinding.instance.removeObserver(lifecycle);
    router.dispose();
    refresh.dispose();
  });
  current = router;
  return router;
});

final class _AccountResumeObserver extends WidgetsBindingObserver {
  _AccountResumeObserver(this.onResume);
  final VoidCallback onResume;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onResume();
  }
}

/// The first moment of the app, while it finds out who is signed in.
class AppStartScreen extends StatelessWidget {
  const AppStartScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HaqLogo(size: 56),
            SizedBox(height: 16),
            EntryBrandWordmark(size: 24),
            SizedBox(height: 24),
            CircularProgressIndicator(),
          ],
        ),
      ),
    ),
  );
}
