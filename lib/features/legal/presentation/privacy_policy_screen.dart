import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_page.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The policy that comes with the app. The web page is made from the same file
/// (tool/build_web_pages.py).
const privacyPolicyAsset = 'assets/content/privacy_policy.json';

typedef _Part = ({String title, List<String> paragraphs});

final _policyProvider = FutureProvider.autoDispose.family<List<_Part>, String>((
  ref,
  language,
) async {
  final policy = jsonDecode(
    await rootBundle.loadString(privacyPolicyAsset),
  ) as Map<String, Object?>;
  return [
    for (final part in policy[language]! as List)
      (
        title: (part as Map)['title'] as String,
        paragraphs: (part['paragraphs'] as List).cast<String>(),
      ),
  ];
}, retry: (_, _) => null);

/// Needs no account and no internet.
class PrivacyPolicyScreen extends ConsumerWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode == 'ur'
        ? 'ur'
        : 'en';
    final parts = ref.watch(_policyProvider(language)).value;
    final theme = Theme.of(context);
    return EntryPage(
      title: text.privacyPolicy,
      children: [
        EntryCard(child: Text(text.policyDraft)),
        const SizedBox(height: 12),
        if (parts == null)
          const LinearProgressIndicator()
        else
          for (final part in parts) ...[
            Text(part.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            for (final paragraph in part.paragraphs) ...[
              Text(paragraph),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}
