import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/route_access.dart';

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
      if (index == 0) context.go(lawyerRequestsPath);
      if (index == 1) context.go(lawyerCasesPath);
      if (index == 2) context.go(lawyerEarningsPath);
      if (index == 3) context.go(lawyerProfilePath);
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
