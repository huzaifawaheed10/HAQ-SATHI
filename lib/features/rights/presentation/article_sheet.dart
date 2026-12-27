import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/feedback_states.dart';
import '../data/article_opening_repository.dart';
import '../data/bundled_rights_content_repository.dart';
import '../domain/rights_article.dart';
import 'exact_text.dart';
import 'listen_button.dart';
import 'request_article.dart';

/// Opens an article over the screen and counts that it was opened.
void showArticleSheet(
  BuildContext context,
  WidgetRef ref,
  RightsArticle article,
) {
  final draft = ref.read(rightsAreDraftsProvider);
  final router = GoRouter.maybeOf(context);
  final chosen = ref.read(requestArticleProvider.notifier);
  // A guest is not counted.
  if (ref.read(signedInUserProvider) != null) {
    unawaited(_count(ref, article.no));
  }
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => Consumer(
      builder: (_, ref, _) => ArticleSheet(
        article: article,
        ur: isUrduContext(context),
        draft: draft,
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

/// Reading works without a connection, so a count that fails is left out
/// without a word.
Future<void> _count(WidgetRef ref, String articleNo) async {
  try {
    await ref.read(articleOpeningRepositoryProvider).count(articleNo);
  } catch (_) {}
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
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (draft) ...[
                const HaqDraftBanner(),
                const SizedBox(height: 12),
              ],
              Text(
                'Art. ${article.no} · ${article.title}',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ListenButton(article: article, ur: ur),
              const SizedBox(height: 12),
              // Each language in its own direction, as in the design.
              Text(
                article.simpleEn,
                style: theme.textTheme.bodyLarge,
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: 12),
              Text(
                article.simpleUr,
                style: theme.textTheme.bodyLarge,
                textDirection: TextDirection.rtl,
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
                    Chip(label: Text(keyword)),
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
      ),
    );
  }
}
