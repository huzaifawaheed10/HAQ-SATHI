import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Texts that come with the app, in English and Urdu. The web page of the
/// policy is made from the same file (tool/build_web_pages.py).
const privacyPolicyAsset = 'assets/content/privacy_policy.json';
const termsAsset = 'assets/content/terms.json';

typedef _Part = ({String title, List<String> paragraphs});

final _textProvider = FutureProvider.autoDispose
    .family<List<_Part>, (String, String)>((ref, key) async {
      final (asset, language) = key;
      // Not kept by the bundle: the provider keeps it while it is shown.
      final document = jsonDecode(
        await rootBundle.loadString(asset, cache: false),
      ) as Map<String, Object?>;
      return [
        for (final part in document[language]! as List)
          (
            title: (part as Map)['title'] as String,
            paragraphs: (part['paragraphs'] as List).cast<String>(),
          ),
      ];
    }, retry: (_, _) => null);

/// The titled paragraphs of [asset], in the language of the app.
class LegalText extends ConsumerWidget {
  const LegalText(this.asset, {super.key});
  final String asset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = Localizations.localeOf(context).languageCode == 'ur'
        ? 'ur'
        : 'en';
    final parts = ref.watch(_textProvider((asset, language))).value;
    if (parts == null) return const LinearProgressIndicator();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
