import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/haq_icons.dart';
import '../../features/account/domain/account_status.dart';
import '../../features/account/presentation/account_resolution_controller.dart';
import '../../l10n/generated/app_localizations.dart';
import '../router/route_access.dart';
import 'entry_header.dart';
import 'lawyer_navigation.dart' show BottomBar;
import 'leave_scope.dart';

/// The tabs of a citizen.
class CitizenNavigation extends ConsumerWidget {
  const CitizenNavigation({super.key, this.selectedIndex = 2});

  /// 0 Rights, 1 Emergency, 2 Lawyers, 3 History. Null selects no tab.
  final int? selectedIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A lawyer or an admin also reads Ask Rights and the Emergency Guide, and
    // has no use for the citizen's tabs there.
    final account = ref.watch(accountResolutionProvider);
    if (account is AccountReady &&
        account.account.role != AccountRole.citizen) {
      // The page still ends above the phone's own buttons.
      return SizedBox(height: MediaQuery.paddingOf(context).bottom);
    }
    final text = AppLocalizations.of(context);
    // It reaches the end of the screen, also under the phone's own buttons.
    final bar = NavigationBar(
      // NavigationBar needs an index in range. With no tab selected, index 0 is
      // passed and the selected look is removed below.
      selectedIndex: selectedIndex ?? 0,
      onDestinationSelected: (index) {
        final path = switch (index) {
          0 => citizenRightsPath,
          1 => citizenEmergencyPath,
          2 => lawyerDirectoryPath,
          _ => citizenHistoryPath,
        };
        unawaited(LeaveScope.openTab(context, path));
      },
      destinations: [
        NavigationDestination(
          icon: const Icon(HaqIcons.chat),
          label: text.citizenNavRights,
        ),
        NavigationDestination(
          icon: const Icon(HaqIcons.warning),
          label: text.citizenNavEmergency,
        ),
        NavigationDestination(
          icon: const Icon(HaqIcons.scales),
          label: text.citizenNavLawyers,
        ),
        NavigationDestination(
          icon: const Icon(HaqIcons.clock),
          label: text.citizenNavHistory,
        ),
      ],
    );
    if (selectedIndex != null && selectedIndex != 1) {
      return BottomBar(child: bar);
    }
    final p = HaqPalette.of(context);
    final theme = NavigationBarTheme.of(context);
    final icons = theme.iconTheme!;
    final labels = theme.labelTextStyle!;
    return BottomBar(
      child: NavigationBarTheme(
        data: selectedIndex == null
            // No tab looks chosen.
            ? theme.copyWith(
                indicatorColor: Colors.transparent,
                indicatorShape: const StadiumBorder(),
                iconTheme: WidgetStatePropertyAll(icons.resolve(const {})),
                labelTextStyle: WidgetStatePropertyAll(
                  labels.resolve(const {}),
                ),
              )
            // The guide's tab is red while it is open, as its page.
            : theme.copyWith(
                indicatorColor: p.redBack,
                iconTheme: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? icons.resolve(states)!.copyWith(color: p.redText)
                      : icons.resolve(states),
                ),
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? labels.resolve(states)!.copyWith(color: p.redText)
                      : labels.resolve(states),
                ),
              ),
        child: bar,
      ),
    );
  }
}
