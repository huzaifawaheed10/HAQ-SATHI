import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/article_review.dart';
import '../domain/rights_article.dart';
import '../domain/short_summary.dart';
import 'article_reviews_provider.dart';
import 'article_sheet.dart';

/// An article of the offline page: one language, marked as stored on the phone.
/// A tap opens the whole article.
class StoredArticle extends ConsumerWidget {
  const StoredArticle({super.key, required this.article});
  final RightsArticle article;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final reviewed = isReviewed(article, ref.watch(articleReviewsProvider));
    void open() => showArticleSheet(context, ref, article);

    final summary = ur ? article.simpleUr : article.simpleEn;
    final short = shortSummary(summary);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: open,
        child: HaqSection(
          title: text.rightsArticleTitle(
            article.no,
            ur ? isolated(article.title) : article.title,
          ),
          end: HaqChip(text.offlineStored),
          gap: 8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              LinkedText.after(
                short == summary ? '$short ' : '$short … ',
                link: text.rightsReadMore,
                onTap: open,
                style: texts.bodyMedium!.copyWith(color: p.inkSoft),
                textDirection: ur ? TextDirection.rtl : TextDirection.ltr,
              ),
              Text(
                reviewed ? text.offlineReviewed : text.offlineNotReviewed,
                style: texts.bodySmall!.copyWith(
                  color: p.green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
