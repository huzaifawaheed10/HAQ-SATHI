import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/route_access.dart';

/// Lawyer bottom navigation. Index 2 is Earnings.
class LawyerNavigation extends StatelessWidget {
  const LawyerNavigation({
    super.key,
    required this.selectedIndex,
    this.ur = false,
    this.confirmLeave,
  });

  final int selectedIndex;
  final bool ur;

  /// Asked before a tab leaves the current screen. The tab opens only when
  /// it answers true; New Case uses it so its entries are not lost.
  final Future<bool> Function()? confirmLeave;

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selectedIndex,
    onDestinationSelected: (index) async {
      final path = switch (index) {
        0 => lawyerRequestsPath,
        1 => lawyerCasesPath,
        2 => lawyerEarningsPath,
        _ => lawyerProfilePath,
      };
      final confirm = confirmLeave;
      if (confirm != null && !await confirm()) return;
      if (context.mounted) context.go(path);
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
