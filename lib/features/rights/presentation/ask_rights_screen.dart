import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/connectivity/connectivity_status.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../discovery/presentation/discovery_style.dart';
import '../data/article_opening_repository.dart';
import '../data/bundled_rights_content_repository.dart';
import '../domain/rights_article.dart';
import '../domain/rights_search.dart';
import 'exact_text.dart';
import 'listen_button.dart';

final rightsArticlesProvider = FutureProvider.autoDispose<List<RightsArticle>>(
  (ref) => ref.watch(rightsContentRepositoryProvider).articles(),
  // Failures show their state at once; no automatic background retries.
  retry: (_, _) => null,
);

/// S07 Ask Rights: searchable, bilingual draft summaries. Every article is
/// labelled as an unreviewed draft.
class AskRightsScreen extends ConsumerStatefulWidget {
  const AskRightsScreen({super.key});

  @override
  ConsumerState<AskRightsScreen> createState() => _AskRightsScreenState();
}

class _AskRightsScreenState extends ConsumerState<AskRightsScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _articleChip;

  void _open(RightsArticle article) {
    unawaited(_count(article));
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ArticleSheet(
        article: article,
        ur: isUrduContext(context),
        draft: ref.read(rightsAreDraftsProvider),
      ),
    );
  }

  /// Reading works without a connection, so a count that fails is left out
  /// without a word.
  Future<void> _count(RightsArticle article) async {
    try {
      await ref.read(articleOpeningRepositoryProvider).count(article.no);
    } catch (_) {}
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final articles = ref.watch(rightsArticlesProvider);
    final drafts = ref.watch(rightsAreDraftsProvider);
    final online = switch (ref.watch(onlineStatusProvider)) {
      AsyncData(:final value) => value,
      _ => true,
    };

    final Widget results = articles.when(
      loading: () => _LoadingCopy(ur: ur),
      error: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HaqEmptyState(
            icon: Icons.error_outline,
            title: ur ? 'حقوق لوڈ نہیں ہو سکے' : 'Rights could not be loaded',
            body: ur
                ? 'دوبارہ کوشش کریں۔'
                : 'Try again. Your device storage may be unavailable.',
            actionLabel: ur ? 'دوبارہ کوشش کریں' : 'Try again',
            onAction: () => ref.invalidate(rightsArticlesProvider),
          ),
        ],
      ),
      data: (items) {
        if (items.isEmpty && !drafts) {
          return HaqEmptyState(
            icon: Icons.menu_book_outlined,
            title: ur
                ? 'ابھی کوئی جائزہ شدہ آرٹیکل نہیں'
                : 'No reviewed articles yet',
            body: ur
                ? 'آرٹیکل قانونی جائزے کے منتظر ہیں، اس لیے اس ورژن میں شامل نہیں۔'
                : 'The articles are waiting for legal review, so this version does not have them.',
          );
        }
        if (items.isEmpty) {
          return HaqEmptyState(
            icon: Icons.menu_book_outlined,
            title: ur ? 'ابھی کوئی آرٹیکل نہیں' : 'No articles yet',
            body: ur
                ? 'حقوق کا مواد ابھی دستیاب نہیں۔'
                : 'Rights content is not available yet.',
          );
        }
        final filtered = [
          for (final article in searchArticles(items, _query))
            if (_articleChip == null || article.no == _articleChip) article,
        ];
        if (filtered.isEmpty) {
          return HaqEmptyState(
            icon: Icons.search_off,
            title: ur ? 'کوئی آرٹیکل نہیں ملا' : 'No article matches',
            body: ur
                ? 'مختصر لفظ لکھیں، جیسے "گرفتاری" یا "police"۔'
                : 'Try a shorter word, such as "arrest" or "police".',
            actionLabel: ur ? 'تلاش صاف کریں' : 'Clear search',
            onAction: () => setState(() {
              _search.clear();
              _query = '';
              _articleChip = null;
            }),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final article in filtered) ...[
              _ArticleTile(
                article: article,
                ur: ur,
                onOpen: () => _open(article),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );

    final chipNumbers = articles.maybeWhen(
      data: (items) => [for (final a in items) a.no],
      orElse: () => const <String>[],
    );

    return EntryPage(
      title: ur ? 'حقوق پوچھیں' : 'Ask Rights',
      compactHeader: true,
      brandedAppBar: true,
      header: EntryScreenHeader.neutral(
        title: ur ? 'حقوق پوچھیں' : 'Ask Rights',
        // Shown only when the device has no connection. Unknown counts as online.
        pill: online ? null : (ur ? 'آف لائن' : 'Offline'),
      ),
      bottomNavigationBar: const CitizenDiscoveryNavigation(selectedIndex: 0),
      children: [
        Text(
          ur
              ? 'بتائیں کیا ہوا، یا آرٹیکل تلاش کریں۔'
              : 'Describe what happened, or search an article.',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        if (!online) ...[
          const HaqOfflineBanner(),
          const SizedBox(height: 8),
          _OfflineRows(ur: ur),
          const SizedBox(height: 12),
        ] else ...[
          OutlinedButton(
            onPressed: () => context.go(lawyerDirectoryPath),
            child: Text(ur ? 'وکیل تلاش کریں' : 'Find a lawyer'),
          ),
          const SizedBox(height: 12),
        ],
        if (drafts) ...[const HaqDraftBanner(), const SizedBox(height: 12)],
        EntryCard(
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ur
                          ? 'ایمرجنسی: پولیس نے کسی کو روکا یا گرفتار کیا'
                          : 'Emergency: police stopped or arrested someone',
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 48),
                        alignment: Alignment.centerLeft,
                      ),
                      onPressed: () => context.go(citizenEmergencyPath),
                      child: Text(
                        ur
                            ? 'ایمرجنسی گائیڈ کھولیں →'
                            : 'Open the emergency guide →',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          enableIMEPersonalizedLearning: false,
          controller: _search,
          decoration: InputDecoration(
            label: FieldLabel(
              ur
                  ? 'صورتحال یا آرٹیکل تلاش کریں'
                  : 'Search situation or article',
            ),
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 4),
        Text(
          ur
              ? 'بولنے کے لیے اپنے کی بورڈ پر مائیک دبائیں۔'
              : 'To speak, tap the microphone on your keyboard.',
          style: theme.textTheme.bodySmall,
        ),
        if (chipNumbers.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            ur ? 'آرٹیکل نمبر کے مطابق دیکھیں' : 'Browse by article',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final no in chipNumbers)
                ChoiceChip(
                  label: Text('Art. $no'),
                  selected: _articleChip == no,
                  onSelected: (selected) =>
                      setState(() => _articleChip = selected ? no : null),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        results,
        const SizedBox(height: 12),
        Text(
          drafts
              ? (ur
                    ? 'خلاصے قانونی جائزے سے پہلے کے مسودے ہیں۔ انہیں قانونی مشورہ نہ سمجھیں۔'
                    : 'These summaries are drafts, not legal advice.')
              : (ur
                    ? 'خلاصے عام معلومات ہیں، قانونی مشورہ نہیں۔'
                    : 'Summaries are general information, not legal advice.'),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _LoadingCopy extends StatelessWidget {
  const _LoadingCopy({required this.ur});
  final bool ur;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const LinearProgressIndicator(),
      const SizedBox(height: 12),
      // Owner decision: "Loading articles…". The Urdu is an unreviewed
      // translation. S23's "You can still read your rights while you wait"
      // is left out here, because the rights are what is loading.
      Text(
        ur ? 'آرٹیکل لوڈ ہو رہے ہیں…' : 'Loading articles…',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 4),
      Text(
        ur ? 'عموماً چند سیکنڈ لگتے ہیں۔' : 'This usually takes a few seconds.',
        textAlign: TextAlign.center,
      ),
    ],
  );
}

class _ArticleTile extends StatelessWidget {
  const _ArticleTile({
    required this.article,
    required this.ur,
    required this.onOpen,
  });
  final RightsArticle article;
  final bool ur;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The summary opens the article; the exact text opens on the card itself.
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: DiscoveryStyle.mint(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Art. ${article.no}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        article.title,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(ur ? article.simpleUr : article.simpleEn),
                const SizedBox(height: 6),
                Text(
                  ur
                      ? 'آرٹیکل ${article.no} پر مبنی · محفوظ خلاصہ'
                      : 'Based on Article ${article.no} · Stored summary',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          ExactText(article: article, ur: ur),
        ],
      ),
    );
  }
}

class _ArticleSheet extends StatelessWidget {
  const _ArticleSheet({
    required this.article,
    required this.ur,
    required this.draft,
  });
  final RightsArticle article;
  final bool ur;
  final bool draft;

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

/// What works offline and what needs a connection. Plain copy only.
class _OfflineRows extends StatelessWidget {
  const _OfflineRows({required this.ur});

  final bool ur;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.check_circle_outline, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ur
                    ? 'حقوق اور بنڈل شدہ ایمرجنسی اقدامات آف لائن کام کرتے ہیں۔'
                    : 'Rights and the bundled Emergency steps work offline.',
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.cloud_off_outlined, color: theme.colorScheme.outline),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ur
                    ? 'محفوظ ایمرجنسی رابطہ نمبر کے لیے انٹرنیٹ چاہیے۔'
                    : 'The saved emergency contact needs a connection.',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
