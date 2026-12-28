import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_page.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'legal_text.dart';

/// Needs no account and no internet.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return EntryPage(
      title: text.termsTitle,
      children: [
        EntryCard(child: Text(text.termsDraft)),
        const SizedBox(height: 12),
        const LegalText(termsAsset),
      ],
    );
  }
}
