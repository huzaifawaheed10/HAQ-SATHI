import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'development_consent.dart';

/// The full privacy text that is accepted, in the exact words of its version.
class ConsentTextScreen extends StatelessWidget {
  const ConsentTextScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return EntryPage(
      title: text.consentTitle,
      showBackButton: true,
      children: [
        Text(text.consentEnglishNotice),
        for (final paragraph in developmentConsentParagraphs)
          Directionality(
            textDirection: TextDirection.ltr,
            child: HaqSection(child: Text(paragraph)),
          ),
      ],
    );
  }
}
