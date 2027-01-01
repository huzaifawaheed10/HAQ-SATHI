import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/platform/device_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/presentation/language_toggle.dart';
import '../domain/legal_content.dart';
import 'article_card.dart';
import 'rights_providers.dart';

class RightsScreen extends ConsumerStatefulWidget {
  const RightsScreen({super.key});

  @override
  ConsumerState<RightsScreen> createState() => _RightsScreenState();
}

class _RightsScreenState extends ConsumerState<RightsScreen> {
  final _question = TextEditingController();
  bool _listening = false;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _speak() async {
    final speech = ref.read(speechInputProvider);
    if (_listening) {
      await speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);
    final started = await speech.start(
      urdu: context.isUrdu,
      onWords: (words) {
        if (mounted) _question.text = words;
      },
      onDone: () {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!started && mounted) {
      setState(() => _listening = false);
      showMessage(context, context.l10n.speechUnavailable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.haq;
    final content = ref.watch(legalContentProvider);
    final search = ref.watch(rightsSearchProvider);
    final articles = content.value?.content.articles ?? const <Article>[];
    return HaqScaffold(
      titleWidget: const BrandTitle(),
      scene: HeaderScene.islamia,
      actions: const [LanguageToggle(onGreen: true)],
      onRefresh: ref.read(legalContentProvider.notifier).refresh,
      children: [
        HaqCard(
          color: c.urgentBackground,
          borderColor: c.urgentBorder,
          onTap: () => context.go('/emergency'),
          child: Row(
            spacing: 12,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: HaqColors.urgent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    '!',
                    textScaler: TextScaler.noScaling,
                    style: context.text.titleMedium?.copyWith(
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.emergencyBanner,
                      style: context.text.titleSmall?.copyWith(
                        color: c.urgentInk,
                      ),
                    ),
                    Text(
                      l.emergencyBannerBody,
                      style: context.text.bodySmall?.copyWith(
                        color: c.urgentInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (content.value?.offline ?? false)
          InfoNote(l.offlineNote, warning: true),
        HaqCard.column(
          children: [
            LabeledField(
              label: l.describeSituation,
              showLabel: false,
              controller: _question,
              hint: l.describeHint,
              maxLines: 4,
              maxLength: 4000,
            ),
            Row(
              spacing: 8,
              children: [
                ActionButton(
                  _listening ? l.stop : l.speak,
                  icon: _listening ? LucideIcons.square : LucideIcons.mic,
                  tone: ActionTone.outline,
                  expand: false,
                  onPressed: _speak,
                ),
                Expanded(
                  child: ActionButton(
                    l.findMyRights,
                    onPressed: () async {
                      FocusScope.of(context).unfocus();
                      if (_question.text.trim().isEmpty) {
                        return showMessage(context, l.describeFirst);
                      }
                      await ref
                          .read(rightsSearchProvider.notifier)
                          .ask(_question.text);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
        if (search != null) ...[
          if (search.notSaved) InfoNote(l.questionNotSaved, warning: true),
          if (search.results.isEmpty)
            MessageState(
              icon: LucideIcons.searchX,
              title: l.noMatch,
              message: l.noMatchBody,
              action: OutlinedButton(
                onPressed: () => context.go('/lawyers'),
                child: Text(l.findLawyer),
              ),
            )
          else ...[
            Text(
              l.resultsFor(search.question),
              style: context.text.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            for (final article in search.results) ArticleCard(article),
            ActionButton(
              l.findLawyer,
              tone: ActionTone.soft,
              onPressed: () async => context.go('/lawyers'),
            ),
          ],
        ],
        HaqCard.column(
          title: l.browseByArticle,
          children: [
            if (content.isLoading && articles.isEmpty)
              const LinearProgressIndicator()
            else if (articles.isEmpty)
              Text(l.noArticlesYet, style: context.text.bodySmall)
            else
              Wrap(
                spacing: 6,
                children: [
                  for (final article in articles)
                    ActionChip(
                      label: Text(l.articleShort(article.number)),
                      tooltip: article.title(urdu: context.isUrdu),
                      onPressed: () =>
                          context.push('/article/${article.number}'),
                    ),
                ],
              ),
          ],
        ),
        InfoNote(l.notAdvice),
      ],
    );
  }
}

class ArticleScreen extends ConsumerWidget {
  const ArticleScreen(this.number, {super.key});

  final String number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articles =
        ref.watch(legalContentProvider).value?.content.articles ??
        const <Article>[];
    final article = articles
        .where((article) => article.number == number)
        .firstOrNull;
    return HaqScaffold(
      title: context.l10n.articleTitle(number),
      children: [
        if (article == null)
          MessageState(
            icon: LucideIcons.bookOpenText,
            title: context.l10n.articleMissing,
          )
        else
          ArticleCard(article, initiallyOpen: true),
        InfoNote(context.l10n.notAdvice),
      ],
    );
  }
}
