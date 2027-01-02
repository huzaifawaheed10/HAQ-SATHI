import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/haq_icons.dart';
import '../router/route_access.dart';
import 'leave_scope.dart';

/// The design's bottom bar has a thin line on top of it. On a narrow phone its
/// letters grow less, so that "Emergency" stays one word.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    ),
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: MediaQuery.sizeOf(context).width < 350 ? 1.1 : 1.3,
      child: child,
    ),
  );
}

/// Lawyer bottom navigation. Index 2 is Earnings.
class LawyerNavigation extends StatelessWidget {
  const LawyerNavigation({
    super.key,
    required this.selectedIndex,
    this.ur = false,
  });

  final int selectedIndex;
  final bool ur;

  @override
  Widget build(BuildContext context) => BottomBar(
    child: NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        final path = switch (index) {
          0 => lawyerRequestsPath,
          1 => lawyerCasesPath,
          2 => lawyerEarningsPath,
          _ => lawyerProfilePath,
        };
        unawaited(LeaveScope.openTab(context, path));
      },
      destinations: [
        NavigationDestination(
          icon: const Icon(HaqIcons.inbox),
          label: ur ? 'درخواستیں' : 'Requests',
        ),
        NavigationDestination(
          icon: const Icon(HaqIcons.briefcase),
          label: ur ? 'مقدمات' : 'Cases',
        ),
        NavigationDestination(
          icon: const Icon(HaqIcons.bars),
          label: ur ? 'آمدنی' : 'Earnings',
        ),
        NavigationDestination(
          icon: const Icon(HaqIcons.person),
          label: ur ? 'پروفائل' : 'Profile',
        ),
      ],
    ),
  );
}
