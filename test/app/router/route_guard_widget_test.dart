import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';

void main() {
  testWidgets(
    'test-only protected route redirects safely and responds to sign-out',
    (tester) async {
      final state = ValueNotifier<AccountResolutionState>(
        const AccountLoading(),
      );
      final router = GoRouter(
        refreshListenable: state,
        redirect: (_, route) => routeAccessRedirect(
          route.uri.path,
          route.uri.path == '/'
              ? RouteRequirement.public
              : RouteRequirement.lawyer,
          state.value,
        ),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('public start')),
          GoRoute(
            path: '/test-lawyer',
            builder: (_, _) => const Text('protected test route'),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      router.go('/test-lawyer');
      await tester.pumpAndSettle();
      expect(find.text('public start'), findsOneWidget);
      expect(find.text('protected test route'), findsNothing);

      state.value = const AccountReady(
        'synthetic',
        AccountStatus(
          role: AccountRole.lawyer,
          isActive: true,
          lawyerStatus: LawyerApplicationStatus.verified,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: true,
        ),
      );
      await tester.pumpAndSettle();
      router.go('/test-lawyer');
      await tester.pumpAndSettle();
      expect(find.text('protected test route'), findsOneWidget);

      state.value = const AccountSignedOut();
      await tester.pumpAndSettle();
      expect(find.text('public start'), findsOneWidget);
      expect(find.text('protected test route'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      router.dispose();
      state.dispose();
    },
  );
}
