import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/platform/device_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../domain/legal_content.dart';

/// Answer card: simple summary first, exact official text one tap away.
class ArticleCard extends ConsumerWidget {
  const ArticleCard(this.article, {this.initiallyOpen = false, super.key});

  final Article article;
  final bool initiallyOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final urdu = context.isUrdu;
    return HaqCard.column(
      children: [
        Row(
          spacing: 12,
          children: [
            Container(
              width: 44,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.haq.mint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text.rich(
                TextSpan(
                  text: '${l.articleBadge}\n',
                  style: const TextStyle(fontSize: 8.5),
                  children: [
                    TextSpan(
                      text: article.number,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                textScaler: TextScaler.noScaling,
                style: context.text.titleSmall?.copyWith(
                  color: context.haq.onMint,
                  height: urdu ? 1.4 : 1.2,
                  letterSpacing: 0,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title(urdu: urdu),
                    style: context.text.titleSmall,
                  ),
                  Text(
                    l.basedOnArticle(article.number),
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        Text(article.summary(urdu: urdu)),
        Row(
          spacing: 8,
          children: [
            ActionButton(
              l.listen,
              icon: LucideIcons.volume2,
              tone: ActionTone.soft,
              expand: false,
              onPressed: () async {
                final spoken = await ref
                    .read(narratorProvider)
                    .speak(article.summary(urdu: urdu), urdu: urdu);
                if (!spoken && context.mounted) {
                  showMessage(context, l.noVoice);
                }
              },
            ),
            Expanded(
              child: Text(
                l.reviewedBy(article.reviewer),
                textAlign: TextAlign.end,
                style: context.text.bodySmall,
              ),
            ),
          ],
        ),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: initiallyOpen,
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text(l.exactText, style: context.text.labelMedium),
            children: [
              // The official source is English, also when the app is in Urdu.
              Directionality(
                textDirection: TextDirection.ltr,
                child: SizedBox(
                  width: double.infinity,
                  child: SelectableText(
                    article.officialText,
                    style: context.text.bodyMedium?.copyWith(
                      fontFamily: AppTheme.bodyFont,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                article.sourcePage == null
                    ? l.sourceLabel(article.amendment)
                    : l.sourceLabelPage(
                        article.amendment,
                        '${article.sourcePage}',
                      ),
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
