import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/connectivity/connectivity_status.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/platform/speech_input.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../account/domain/account_status.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../discovery/presentation/discovery_style.dart';
import '../data/bundled_rights_content_repository.dart';
import '../domain/rights_article.dart';
import '../domain/rights_search.dart';
import 'article_card.dart';
import 'question_keeper.dart';

final rightsArticlesProvider = FutureProvider.autoDispose<List<RightsArticle>>(
  (ref) => ref.watch(rightsContentRepositoryProvider).articles(),
  // Failures show their state at once; no automatic background retries.
  retry: (_, _) => null,
);

/// The most articles that answer one question.
const _answers = 3;

/// The articles people need most. The card below them has all.
const _common = ['9', '10', '10A', '13', '14', '19', '25', '25A'];

/// S07 Ask Rights: a question in Urdu or English, and the articles of the
/// Constitution that match it. S22 is the same screen without internet.
class AskRightsScreen extends ConsumerStatefulWidget {
  const AskRightsScreen({super.key});

  @override
  ConsumerState<AskRightsScreen> createState() => _AskRightsScreenState();
}

enum _Notice { empty, noSpeech }

class _AskRightsScreenState extends ConsumerState<AskRightsScreen> {
  final _question = TextEditingController();

  /// The numbers of the articles on the cards. Null before the first question:
  /// then it is the one on arrest, as in the design.
  List<String>? _shown;
  _Notice? _notice;
  bool _listening = false;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  void _find() {
    final question = _question.text.trim();
    // The answer needs the room of the keyboard.
    FocusScope.of(context).unfocus();
    if (question.isEmpty) {
      setState(() => _notice = _Notice.empty);
      return;
    }
    final articles = ref.read(rightsArticlesProvider).value;
    if (articles == null) return;
    final named = articleNamed(articles, question);
    final found = named != null
        ? [named.no]
        : [
            for (final article in searchArticles(
              articles,
              question,
            ).take(_answers))
              article.no,
          ];
    setState(() {
      _notice = null;
      _shown = found;
    });
    // Looking up a number is not a question.
    if (named == null) {
      unawaited(keepQuestion(ref, question, found).catchError((Object _) {}));
    }
  }

  void _pick(BuildContext chip, String number) {
    setState(() => _shown = [number]);
    // The card is near the top, and the chips can be far below it.
    unawaited(
      Scrollable.of(chip).position.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      ),
    );
  }

  Future<void> _speak() async {
    final urdu = isUrduContext(context);
    setState(() {
      _notice = null;
      _listening = true;
    });
    String? words;
    var failed = false;
    try {
      words = await ref.read(speechInputProvider).listen(urdu: urdu);
    } on SpeechUnavailable {
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      _listening = false;
      if (failed) _notice = _Notice.noSpeech;
      if (words != null) _question.text = words;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final state = ref.watch(rightsArticlesProvider);
    final articles = state.value ?? const <RightsArticle>[];
    // Unknown counts as online.
    final online = ref.watch(onlineStatusProvider).value ?? true;
    final account = ref.watch(accountResolutionProvider);
    // Lawyers and administrators read here too, but look for no lawyer.
    final citizen =
        account is! AccountReady || account.account.role == AccountRole.citizen;

    final shown =
        _shown ??
        [
          if (articles.any((article) => article.no == '10'))
            '10'
          else if (articles.isNotEmpty)
            articles.first.no,
        ];

    Widget chips(Iterable<String> numbers, String Function(String) label) =>
        Builder(
          builder: (context) => Wrap(
            spacing: 6,
            children: [
              for (final number in numbers)
                HaqChoice(
                  label: label(number),
                  selected: shown.contains(number),
                  onSelected: (_) => _pick(context, number),
                ),
            ],
          ),
        );

    final notice = switch (_notice) {
      _Notice.empty => text.rightsAskFirst,
      _Notice.noSpeech => text.rightsNoSpeech,
      null => null,
    };
    final composer = EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            enableIMEPersonalizedLearning: false,
            controller: _question,
            minLines: 1,
            maxLines: 4,
            maxLength: 4000,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _find(),
            decoration: InputDecoration(
              hintText: text.rightsHint,
              counterText: '',
            ),
          ),
          if (notice != null) ...[
            const SizedBox(height: 6),
            Semantics(
              liveRegion: true,
              child: Text(
                notice,
                style: texts.bodySmall!.copyWith(color: p.redInk),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              OutlinedButton(
                onPressed: _listening ? null : _speak,
                child: Text(text.rightsSpeak),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _find,
                  child: Text(text.rightsFind, textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final answer = <Widget>[
      if (state.isLoading)
        _Loading(ur: ur)
      else if (state.hasError)
        HaqEmptyState(
          icon: Icons.error_outline,
          title: ur ? 'حقوق لوڈ نہیں ہو سکے' : 'Rights could not be loaded',
          body: ur
              ? 'دوبارہ کوشش کریں۔'
              : 'Try again. Your device storage may be unavailable.',
          actionLabel: ur ? 'دوبارہ کوشش کریں' : 'Try again',
          onAction: () => ref.invalidate(rightsArticlesProvider),
        )
      else if (articles.isEmpty)
        ref.watch(rightsAreDraftsProvider)
            ? HaqEmptyState(
                icon: Icons.menu_book_outlined,
                title: ur ? 'ابھی کوئی آرٹیکل نہیں' : 'No articles yet',
                body: ur
                    ? 'حقوق کا مواد ابھی دستیاب نہیں۔'
                    : 'Rights content is not available yet.',
              )
            : HaqEmptyState(
                icon: Icons.menu_book_outlined,
                title: ur
                    ? 'ابھی کوئی جائزہ شدہ آرٹیکل نہیں'
                    : 'No reviewed articles yet',
                body: ur
                    ? 'آرٹیکل قانونی جائزے کے منتظر ہیں، اس لیے اس ورژن میں شامل نہیں۔'
                    : 'The articles are waiting for legal review, so this version does not have them.',
              )
      else if (shown.isEmpty)
        HaqEmptyState(
          icon: Icons.search_off,
          title: text.rightsNoMatch,
          body: text.rightsNoMatchHelp,
        )
      else
        for (final number in shown)
          for (final article in articles)
            if (article.no == number)
              ArticleCard(
                key: ValueKey(number),
                article: article,
                offline: !online,
              ),
    ];

    final browse = <Widget>[
      if (articles.isNotEmpty) ...[
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              text.rightsBrowse,
              style: texts.labelMedium!.copyWith(color: p.mute),
            ),
            chips(
              _common.where(
                (number) => articles.any((article) => article.no == number),
              ),
              (number) => number,
            ),
          ],
        ),
        EntryCard(
          title: text.rightsBrowse,
          child: chips(
            articles.map((article) => article.no),
            (number) => articleChip(number, ur: ur),
          ),
        ),
      ],
    ];

    return EntryPage(
      title: ur ? 'حقوق پوچھیں' : 'Ask Rights',
      wordmark: online,
      languagePill: online,
      chip: online ? null : HaqChip(text.offlineChip),
      bottomNavigationBar: const CitizenDiscoveryNavigation(selectedIndex: 0),
      gap: 10,
      children: online
          ? [const _EmergencyCard(), composer, ...answer, ...browse]
          : [
              const HaqOfflineBanner(),
              composer,
              ...answer,
              if (citizen) ...[
                FilledButton(
                  onPressed: null,
                  child: Text(
                    text.offlineFindLawyer,
                    textAlign: TextAlign.center,
                  ),
                ),
                Text(
                  text.offlineSync,
                  textAlign: TextAlign.center,
                  style: texts.bodySmall!.copyWith(color: p.mute),
                ),
              ],
              EntryCard(
                title: text.offlineWorks,
                child: _Lines(Icons.check_rounded, [
                  text.offlineWorksArticles,
                  text.offlineWorksGuide,
                  text.offlineWorksHistory,
                ]),
              ),
              EntryCard(
                title: text.offlineNeeds,
                child: _Lines(Icons.remove_rounded, [
                  text.offlineNeedsLawyers,
                  text.offlineNeedsUpdates,
                ]),
              ),
              ...browse,
            ],
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines(this.icon, this.lines);
  final IconData icon;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, line) in lines.indexed) ...[
        if (index > 0) const SizedBox(height: 6),
        HaqCheckLine(line, icon: icon),
      ],
    ],
  );
}

/// The way to the Emergency Guide, above everything else.
class _EmergencyCard extends StatelessWidget {
  const _EmergencyCard();

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: p.redLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: p.redLine),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.go(citizenEmergencyPath),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: HaqPalette.urgentRed,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.priority_high_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text.rightsEmergency,
                          style: texts.bodyMedium!.copyWith(
                            color: p.redInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          text.rightsEmergencyOpens,
                          style: texts.bodySmall!.copyWith(color: p.redInk),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.ur});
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
