import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../router/route_access.dart';
import 'leave_scope.dart';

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
  Widget build(BuildContext context) => NavigationBar(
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
        icon: const Icon(Icons.inbox_outlined),
        label: ur ? 'درخواستیں' : 'Requests',
      ),
      NavigationDestination(
        icon: const Icon(Icons.work_outline),
        label: ur ? 'مقدمات' : 'Cases',
      ),
      NavigationDestination(
        icon: const Icon(Icons.bar_chart),
        label: ur ? 'آمدنی' : 'Earnings',
      ),
      NavigationDestination(
        icon: const Icon(Icons.person_outline),
        label: ur ? 'پروفائل' : 'Profile',
      ),
    ],
  );
}
