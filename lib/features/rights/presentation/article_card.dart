import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/article_review.dart';
import '../domain/rights_article.dart';
import '../domain/short_summary.dart';
import 'article_reviews_provider.dart';
import 'article_sheet.dart';
import 'listen_button.dart';

/// An article with its summaries. A tap opens the whole article.
class ArticleCard extends ConsumerStatefulWidget {
  const ArticleCard({super.key, required this.article, this.offline = false});
  final RightsArticle article;

  /// As on the offline screen: one language, marked as stored on the phone.
  final bool offline;

  @override
  ConsumerState<ArticleCard> createState() => _ArticleCardState();
}

class _ArticleCardState extends ConsumerState<ArticleCard> {
  /// A new Listen button each time, so that reading ends when the sheet opens.
  int _opened = 0;

  void _open() {
    setState(() => _opened++);
    showArticleSheet(context, ref, widget.article);
  }

  Widget _summary(String text, {required bool urdu, required Color color}) {
    final short = shortSummary(text);
    final direction = urdu ? TextDirection.rtl : TextDirection.ltr;
    final style = Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: color,
      // Urdu letters need higher lines, also in the English app.
      height: urdu ? 2 : null,
    );
    if (short == text) {
      return Text(text, style: style, textDirection: direction);
    }
    return LinkedText.after(
      '$short … ',
      link: AppLocalizations.of(context).rightsReadMore,
      onTap: _open,
      style: style,
      textDirection: direction,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final article = widget.article;
    final reviewed = isReviewed(article, ref.watch(articleReviewsProvider));

    final Widget content;
    if (widget.offline) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  text.rightsArticleTitle(
                    article.no,
                    ur ? isolated(article.title) : article.title,
                  ),
                  style: texts.titleSmall,
                ),
              ),
              const SizedBox(width: 8),
              HaqChip(text.offlineStored),
            ],
          ),
          const SizedBox(height: 6),
          _summary(
            ur ? article.simpleUr : article.simpleEn,
            urdu: ur,
            color: p.mute,
          ),
          const SizedBox(height: 6),
          Text(
            reviewed ? text.offlineReviewed : text.offlineNotReviewed,
            style: texts.labelMedium!.copyWith(color: p.green),
          ),
        ],
      );
    } else {
      final summaries = [
        _summary(article.simpleEn, urdu: false, color: p.ink),
        _summary(article.simpleUr, urdu: true, color: p.green),
      ];
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Badge(article.no),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(article.title, style: texts.titleSmall),
                    Text(
                      text.rightsConstitution,
                      style: texts.bodySmall!.copyWith(color: p.mute),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...switch (ur ? summaries.reversed.toList() : summaries) {
            [final first, final second] => [
              first,
              const SizedBox(height: 6),
              second,
            ],
            _ => summaries,
          },
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ListenButton(
                  key: ValueKey(_opened),
                  article: article,
                  ur: ur,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                reviewed ? text.rightsReviewed : text.rightsNotReviewed,
                style: texts.bodySmall!.copyWith(color: p.mute),
              ),
            ],
          ),
        ],
      );
    }
    return EntryCard(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(onTap: _open, child: content),
      ),
    );
  }
}

/// The number of the article in a round box.
class _Badge extends StatelessWidget {
  const _Badge(this.number);
  final String number;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    const style = TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w800);
    final ur = isUrduContext(context);
    return Semantics(
      label: articleChip(number, ur: ur),
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: p.mint,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                ur ? 'آرٹیکل' : 'ART.',
                style: style.copyWith(
                  fontSize: 9,
                  height: ur ? 1.8 : 1.1,
                  color: p.green,
                ),
              ),
              Text(
                number,
                style: style.copyWith(
                  fontSize: 13,
                  height: 1.2,
                  color: p.green,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
