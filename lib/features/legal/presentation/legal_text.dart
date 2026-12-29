import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/open_page.dart';

/// Texts that come with the app, in English and Urdu.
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
            _Paragraph(paragraph),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// A paragraph, which can hold one link: [words](address).
class _Paragraph extends ConsumerWidget {
  const _Paragraph(this.text);
  final String text;
  static final _link = RegExp(r'\[([^\]]+)\]\((https://[^)]+)\)');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = _link.firstMatch(text);
    if (link == null) return Text(text);
    return LinkedText(
      text.replaceFirst(_link, '[${link[1]}]'),
      style: Theme.of(context).textTheme.bodyMedium,
      onTap: [() => openPage(context, ref, Uri.parse(link[2]!))],
    );
  }
}
