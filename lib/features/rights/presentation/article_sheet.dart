import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/text/mid_dot.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/article_review.dart';
import '../domain/rights_article.dart';
import 'article_reviews_provider.dart';
import 'exact_text.dart';
import 'listen_button.dart';
import 'request_article.dart';

/// Opens an article over the screen.
void showArticleSheet(
  BuildContext context,
  WidgetRef ref,
  RightsArticle article,
) {
  final router = GoRouter.maybeOf(context);
  final chosen = ref.read(requestArticleProvider.notifier);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => Consumer(
      builder: (_, ref, _) => ArticleSheet(
        article: article,
        ur: isUrduContext(context),
        draft: !isReviewed(article, ref.watch(articleReviewsProvider)),
        // Only a citizen can send a request.
        onAskLawyer: ref.watch(citizenOwnerProvider) == null || router == null
            ? null
            : () {
                chosen.remember(article.no);
                Navigator.of(sheet).pop();
                router.go(lawyerDirectoryPath);
              },
      ),
    ),
  );
}

/// One article: its summary in both languages, its exact text and its words.
class ArticleSheet extends StatelessWidget {
  const ArticleSheet({
    super.key,
    required this.article,
    required this.ur,
    required this.draft,
    this.onAskLawyer,
  });
  final RightsArticle article;
  final bool ur;
  final bool draft;

  /// Null for a reader who cannot send a request.
  final VoidCallback? onAskLawyer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: sheetMargins,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (draft) ...[const HaqDraftBanner(), const SizedBox(height: 12)],
            Text(
              'Art. ${article.no}$midDot${article.title}',
              style: theme.textTheme.titleLarge!.merge(
                AppTheme.linesOf(urdu: false, title: true),
              ),
            ),
            const SizedBox(height: 12),
            ListenButton(article: article, ur: ur),
            const SizedBox(height: 12),
            // Each language in its own direction, as in the design.
            Text(
              article.simpleEn,
              textDirection: TextDirection.ltr,
              style: AppTheme.linesOf(urdu: false),
            ),
            const SizedBox(height: 12),
            Text(
              article.simpleUr,
              textDirection: TextDirection.rtl,
              style: AppTheme.linesOf(urdu: true),
            ),
            const SizedBox(height: 8),
            ExactText(article: article, ur: ur),
            const SizedBox(height: 16),
            Text(
              ur ? 'اہم الفاظ' : 'Keywords',
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final keyword
                    in (ur && article.keywordsUr.isNotEmpty
                            ? article.keywordsUr
                            : article.keywords)
                        .take(12))
                  HaqChip(keyword),
              ],
            ),
            const SizedBox(height: 16),
            if (onAskLawyer case final ask?) ...[
              OutlinedButton(
                onPressed: ask,
                child: Text(
                  ur
                      ? 'اس بارے میں وکیل سے بات کریں'
                      : 'Talk to a lawyer about this',
                ),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(ur ? 'بند کریں' : 'Close'),
            ),
          ],
        ),
      ),
    );
  }
}
