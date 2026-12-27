import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../router/route_access.dart';

/// Ask Rights and the Emergency Guide. They need no account and no internet,
/// so every screen that could be a person's last stop offers them.
class PublicHelpLinks extends StatelessWidget {
  const PublicHelpLinks({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: () => context.push(citizenRightsPath),
          icon: const Icon(Icons.chat_bubble_outline),
          label: Text(text.askRights),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.push(citizenEmergencyPath),
          icon: const Icon(Icons.warning_amber_outlined),
          label: Text(text.emergencyGuide),
        ),
      ],
    );
  }
}
