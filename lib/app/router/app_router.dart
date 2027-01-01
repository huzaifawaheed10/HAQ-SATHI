import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n_context.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/haq_widgets.dart';
import '../../features/admin/domain/admin.dart';
import '../../features/admin/presentation/admin_content_screens.dart';
import '../../features/admin/presentation/admin_screens.dart';
import '../../features/auth/presentation/account_state_screens.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/consent_screen.dart';
import '../../features/auth/presentation/delete_account_screen.dart';
import '../../features/auth/presentation/session_providers.dart';
import '../../features/cases/presentation/case_form_screen.dart';
import '../../features/cases/presentation/case_widgets.dart';
import '../../features/cases/presentation/cases_screen.dart';
import '../../features/discovery/presentation/discover_screen.dart';
import '../../features/discovery/presentation/filter_screen.dart';
import '../../features/discovery/presentation/portfolio_screen.dart';
import '../../features/earnings/presentation/earnings_screen.dart';
import '../../features/emergency/presentation/emergency_screen.dart';
import '../../features/notifications/presentation/notification_bell.dart';
import '../../features/profile/presentation/citizen_profile_screen.dart';
import '../../features/profile/presentation/lawyer_profile_screen.dart';
import '../../features/profile/presentation/privacy_screen.dart';
import '../../features/profile/presentation/sharing_screen.dart';
import '../../features/requests/presentation/history_screen.dart';
import '../../features/requests/presentation/lawyer_requests_screen.dart';
import '../../features/requests/presentation/send_request_screen.dart';
import '../../features/rights/presentation/rights_screen.dart';
import 'app_redirect.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final changes = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => changes.value++);
  ref.listen(
    settingsProvider.select((settings) => settings.enteredAsGuest),
    (_, _) => changes.value++,
  );

  final router = GoRouter(
    refreshListenable: changes,
    redirect: (_, state) {
      final session = ref.read(sessionProvider);
      final settings = ref.read(settingsProvider);
      return redirectFor(
        state.uri.path,
        loaded: session.hasValue || session.hasError,
        session: session.value,
        guest: settings.enteredAsGuest,
        registerAsLawyer: settings.registerAsLawyer,
      );
    },
    errorBuilder: (_, _) => const SplashScreen(),
    routes: [
      _page('/', (_) => const SplashScreen()),
      _page('/auth', (_) => const AuthScreen()),
      _page('/new-password', (_) => const NewPasswordScreen()),
      _page('/consent', (_) => const ConsentScreen()),
      _page('/privacy', (_) => const PrivacyScreen()),
      _page('/delete-account', (_) => const DeleteAccountScreen()),
      _page('/account-unavailable', (_) => const AccountUnavailableScreen()),
      _page('/deactivated', (_) => const DeactivatedScreen()),
      _page('/suspended', (_) => const SuspendedLawyerScreen()),
      _page('/sharing', (_) => const SharingScreen()),
      _page('/notifications', (_) => const NotificationsScreen()),
      _page('/profile', (_) => const CitizenProfileScreen()),
      _page('/lawyer-application', (_) => const LawyerApplicationScreen()),
      _page('/article/:id', (state) => ArticleScreen(_id(state))),
      _page('/shared-case/:id', (state) => SharedCaseScreen(_id(state))),
      _page('/lawyers/filter', (_) => const FilterScreen()),
      _page('/lawyers/:id', (state) => PortfolioScreen(_id(state))),
      _page('/lawyers/:id/request', (state) => SendRequestScreen(_id(state))),
      _page('/lawyers/:id/report', (state) => ReportLawyerScreen(_id(state))),
      _page(
        '/lawyer/cases/new',
        (state) =>
            CaseFormScreen(requestId: state.uri.queryParameters['request']),
      ),
      _page('/lawyer/cases/:id', (state) => CaseDetailScreen(_id(state))),
      _page(
        '/lawyer/cases/:id/edit',
        (state) => CaseFormScreen(caseId: _id(state)),
      ),
      _page('/admin/audit', (_) => const AdminAuditScreen()),
      _page('/admin/guide', (_) => const AdminGuideScreen()),
      _page(
        '/admin/helpline',
        (state) => AdminHelplineScreen(state.extra as HelplineRecord?),
      ),
      _page('/admin/lawyers/:id', (state) => AdminLawyerScreen(_id(state))),
      _page('/admin/articles/:id', (state) => AdminArticleScreen(_id(state))),
      _shell(
        (context) {
          final l = context.l10n;
          return [
            (LucideIcons.messageCircle, l.tabRights),
            (LucideIcons.triangleAlert, l.tabEmergency),
            (LucideIcons.scale, l.tabLawyers),
            (LucideIcons.user, l.history),
          ];
        },
        {
          '/rights': const RightsScreen(),
          '/emergency': const EmergencyScreen(),
          '/lawyers': const DiscoverScreen(),
          '/history': const HistoryScreen(),
        },
      ),
      _shell(
        (context) {
          final l = context.l10n;
          return [
            (LucideIcons.inbox, l.tabRequests),
            (LucideIcons.briefcase, l.tabCases),
            (LucideIcons.chartNoAxesColumn, l.earnings),
            (LucideIcons.user, l.profile),
          ];
        },
        {
          '/lawyer/requests': const LawyerRequestsScreen(),
          '/lawyer/cases': const CasesScreen(),
          '/lawyer/earnings': const EarningsScreen(),
          '/lawyer/profile': const LawyerProfileScreen(),
        },
      ),
      _shell(
        (context) {
          final l = context.l10n;
          return [
            (LucideIcons.layoutDashboard, l.adminOverview),
            (LucideIcons.shieldCheck, l.tabLawyers),
            (LucideIcons.flag, l.reports),
            (LucideIcons.bookOpenText, l.tabContent),
          ];
        },
        {
          '/admin': const AdminOverviewScreen(),
          '/admin/lawyers': const AdminLawyersScreen(),
          '/admin/reports': const AdminReportsScreen(),
          '/admin/content': const AdminContentScreen(),
        },
      ),
    ],
  );

  final recovery = ref
      .watch(authRepositoryProvider)
      .passwordRecoveries
      .listen((_) => router.go('/new-password'));
  ref.onDispose(() {
    recovery.cancel();
    router.dispose();
    changes.dispose();
  });
  return router;
});

GoRoute _page(String path, Widget Function(GoRouterState state) build) =>
    GoRoute(path: path, builder: (_, state) => build(state));

String _id(GoRouterState state) => state.pathParameters['id']!;

StatefulShellRoute _shell(
  List<(IconData, String)> Function(BuildContext context) tabs,
  Map<String, Widget> screens,
) => StatefulShellRoute.indexedStack(
  builder: (context, _, shell) => Scaffold(
    body: shell,
    bottomNavigationBar: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.haq.line)),
      ),
      child: _RoleNavigation(shell, tabs(context)),
    ),
  ),
  branches: [
    for (final MapEntry(key: path, value: screen) in screens.entries)
      StatefulShellBranch(routes: [_page(path, (_) => screen)]),
  ],
);

class _RoleNavigation extends StatelessWidget {
  const _RoleNavigation(this.shell, this.tabs);

  final StatefulNavigationShell shell;
  final List<(IconData, String)> tabs;

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    final theme = NavigationBarTheme.of(context);
    // The emergency tab turns red when open, as in the design.
    final urgent = tabs[shell.currentIndex].$1 == LucideIcons.triangleAlert;
    return NavigationBarTheme(
      data: !urgent
          ? theme
          : theme.copyWith(
              indicatorColor: c.urgentBackground,
              iconTheme: WidgetStateProperty.resolveWith(
                (states) => IconThemeData(
                  size: 20,
                  color: states.contains(WidgetState.selected)
                      ? c.urgentInk
                      : c.mute,
                ),
              ),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final style = theme.labelTextStyle?.resolve(states);
                return states.contains(WidgetState.selected)
                    ? style?.copyWith(color: c.urgentInk)
                    : style;
              }),
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwatiBorder(urgent: urgent),
          NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (index) => shell.goBranch(
              index,
              initialLocation: index == shell.currentIndex,
            ),
            destinations: [
              for (final (icon, label) in tabs)
                NavigationDestination(icon: Icon(icon), label: label),
            ],
          ),
        ],
      ),
    );
  }
}
