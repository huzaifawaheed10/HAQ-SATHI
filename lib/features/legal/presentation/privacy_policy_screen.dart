import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/not_government_notice.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'legal_text.dart';

/// Needs no account and no internet.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return EntryPage(
      title: text.privacyPolicy,
      showBackButton: true,
      children: [
        HaqSection(child: Text(text.termsDraft)),
        const SizedBox(height: 12),
        const LegalText(privacyPolicyAsset),
        const SizedBox(height: 12),
        const NotGovernmentNotice(),
      ],
    );
  }
}
