import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/account_resolution_controller.dart';
import '../../features/account/presentation/account_screen.dart';
import '../../features/account/presentation/consent_screen.dart';
import '../../features/auth/presentation/authentication_controller.dart';
import '../../features/auth/presentation/authentication_screen.dart';
import '../../l10n/generated/app_localizations.dart';
import 'route_access.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(accountResolutionProvider, (_, _) => refresh.value++);
  ref.listen(authenticationControllerProvider, (_, _) => refresh.value++);
  final lifecycle = _AccountResumeObserver(() {
    ref.read(accountResolutionProvider.notifier).retry();
  });
  WidgetsBinding.instance.addObserver(lifecycle);
  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      return entryRedirect(
        state.uri.path,
        ref.read(accountResolutionProvider),
        ref.read(authenticationControllerProvider),
      );
    },
    routes: [
      GoRoute(path: '/', builder: (context, _) => const AppStartScreen()),
      GoRoute(
        path: '/auth',
        builder: (context, _) => const AuthenticationScreen(),
      ),
      GoRoute(path: '/account', builder: (context, _) => const AccountScreen()),
      GoRoute(path: '/consent', builder: (context, _) => const ConsentScreen()),
    ],
  );

  ref.onDispose(() {
    WidgetsBinding.instance.removeObserver(lifecycle);
    router.dispose();
    refresh.dispose();
  });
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

class AppStartScreen extends ConsumerWidget {
  const AppStartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final title = AppLocalizations.of(context).appTitle;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'HS',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 24),
            if (ref.watch(accountResolutionProvider) is AccountLoading)
              const CircularProgressIndicator()
            else
              FilledButton(
                onPressed: () => context.go('/auth'),
                child: Text(AppLocalizations.of(context).getStarted),
              ),
          ],
        ),
      ),
    );
  }
}
