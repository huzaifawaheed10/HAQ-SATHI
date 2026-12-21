import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_access.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Destinations without implemented routes are shown disabled, never fabricated.
class CitizenDiscoveryNavigation extends StatelessWidget {
  const CitizenDiscoveryNavigation({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: NavigationBar(
        selectedIndex: 2,
        onDestinationSelected: (index) {
          if (index == 2) context.go(lawyerDirectoryPath);
          if (index == 3) context.go(citizenHistoryPath);
        },
        destinations: [
          NavigationDestination(
            enabled: false,
            icon: const Icon(Icons.chat_bubble_outline),
            label: text.citizenNavRights,
          ),
          NavigationDestination(
            enabled: false,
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
