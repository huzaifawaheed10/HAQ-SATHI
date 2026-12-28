import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/domain/account_status.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/lawyer_navigation.dart' show BottomBar;
import '../../../app/widgets/leave_scope.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Destinations without implemented routes are shown disabled, never fabricated.
class CitizenDiscoveryNavigation extends ConsumerWidget {
  const CitizenDiscoveryNavigation({super.key, this.selectedIndex = 2});

  /// 0 Rights, 1 Emergency, 2 Lawyers, 3 History. Null selects no tab.
  final int? selectedIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A lawyer or an admin also reads Ask Rights and the Emergency Guide, and
    // has no use for the citizen's tabs there.
    final account = ref.watch(accountResolutionProvider);
    if (account is AccountReady &&
        account.account.role != AccountRole.citizen) {
      return const SizedBox.shrink();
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
          icon: const Icon(Icons.chat_bubble_outline),
          label: text.citizenNavRights,
        ),
        NavigationDestination(
          icon: const Icon(Icons.warning_amber_outlined),
          label: text.citizenNavEmergency,
        ),
        NavigationDestination(
          icon: const Icon(Icons.balance),
          label: text.citizenNavLawyers,
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_outline),
          label: text.citizenNavHistory,
        ),
      ],
    );
    // The guide's tab is red while it is open, as its bar.
    if (selectedIndex == 1) {
      final p = HaqPalette.of(context);
      final theme = NavigationBarTheme.of(context);
      return BottomBar(
        child: NavigationBarTheme(
          data: theme.copyWith(
            indicatorColor: p.redLight,
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final icon = theme.iconTheme!.resolve(states)!;
              return states.contains(WidgetState.selected)
                  ? icon.copyWith(color: p.redInk)
                  : icon;
            }),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final label = theme.labelTextStyle!.resolve(states)!;
              return states.contains(WidgetState.selected)
                  ? label.copyWith(color: p.redInk)
                  : label;
            }),
          ),
          child: bar,
        ),
      );
    }
    if (selectedIndex != null) {
      return BottomBar(child: bar);
    }
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return BottomBar(
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          indicatorColor: Colors.transparent,
          iconTheme: WidgetStatePropertyAll(IconThemeData(color: muted)),
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: muted),
          ),
        ),
        child: bar,
      ),
    );
  }
}

/// Palette from the approved discovery and portfolio frames.
abstract final class DiscoveryStyle {
  static Color green(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xff67c49e)
      : const Color(0xff134e3a);
  static Color mint(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xff1a2e25)
      : const Color(0xffe3efe9);

  static Widget initials(BuildContext context, String? name) {
    final words = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final letters = words
        .take(2)
        .map((word) => String.fromCharCode(word.runes.first))
        .join();
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: green(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        letters.isEmpty ? '?' : letters,
        style: TextStyle(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xff0c1411)
              : Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  static Widget badge(BuildContext context, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: mint(context),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(color: green(context), fontWeight: FontWeight.w700),
    ),
  );
}
