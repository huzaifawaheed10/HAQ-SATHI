import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/connectivity/connectivity_status.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/citizen_navigation.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/profile_button.dart';
import '../../../core/platform/speech_input.dart';
import '../../../core/text/text_size.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../core/theme/haq_key.dart' show paintSunk;
import '../../../l10n/generated/app_localizations.dart';
import '../../account/domain/account_status.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../data/bundled_rights_content_repository.dart';
import '../domain/article_review.dart';
import '../domain/rights_article.dart';
import '../domain/rights_search.dart';
import 'article_reviews_provider.dart';
import 'article_sheet.dart';
import 'bookshelf.dart';
import 'listen_button.dart';
import 'question_keeper.dart';
import 'rights_book.dart';
import 'stored_article.dart';

final rightsArticlesProvider = FutureProvider.autoDispose<List<RightsArticle>>(
  (ref) => ref.watch(rightsContentRepositoryProvider).articles(),
  // Failures show their state at once; no automatic background retries.
  retry: (_, _) => null,
);

/// The most articles that answer one question.
const _answers = 3;

/// S07 Ask Rights: a question in Urdu or English, and the articles of the
/// Constitution that match it, as law books on a shelf. The one that fits best
/// comes out and opens. S22 is the same screen without internet.
class AskRightsScreen extends ConsumerStatefulWidget {
  const AskRightsScreen({super.key});

  @override
  ConsumerState<AskRightsScreen> createState() => _AskRightsScreenState();
}

enum _Notice { empty, noSpeech }

class _AskRightsScreenState extends ConsumerState<AskRightsScreen>
    with TickerProviderStateMixin {
  final _question = TextEditingController();
  final _shelf = ScrollController();

  /// Keeps the question while the internet comes and goes.
  final _composer = GlobalKey();
  final _shelfPlace = GlobalKey();
  final _desk = GlobalKey();

  /// Out of the shelf, and back again.
  late final _coming = AnimationController(
    vsync: this,
    duration: RightsBook.comingTime,
  );
  late final _going = AnimationController(
    vsync: this,
    duration: RightsBook.goingTime,
  );

  /// The number of the open article, and the others that match. No book is open
  /// before the first question.
  String? _book;
  List<String> _also = const [];
  bool _noMatch = false;
  int _page = 0;

  /// Whether the [_book] has left the shelf, and where its place is.
  bool _out = false;
  Offset? _from;

  /// Counts the books that were asked for. A new one ends the way of the last.
  int _takes = 0;

  /// The question that was answered. While another one is typed, the book that
  /// fits looks out of the shelf.
  String _asked = '';
  String? _fits;

  _Notice? _notice;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _question.addListener(_look);
  }

  @override
  void dispose() {
    _question.dispose();
    _shelf.dispose();
    _coming.dispose();
    _going.dispose();
    super.dispose();
  }

  void _look() {
    final question = _question.text.trim();
    final articles = ref.read(rightsArticlesProvider).value ?? const [];
    final fits = question.isEmpty || question == _asked
        ? null
        : searchArticles(articles, question).firstOrNull?.no;
    // Who begins to write needs no reminder.
    final notice = _notice == _Notice.empty && question.isNotEmpty
        ? null
        : _notice;
    if (fits == _fits && notice == _notice) return;
    final another = fits != null && fits != _fits;
    setState(() {
      _fits = fits;
      _notice = notice;
    });
    if (another) unawaited(_showOnShelf(fits));
  }

  void _find() {
    final question = _question.text.trim();
    _closeKeyboard();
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
    _asked = question;
    _fits = null;
    _notice = null;
    if (found.isEmpty) {
      _takes++;
      setState(() {
        _book = null;
        _also = const [];
        _out = false;
        _noMatch = true;
      });
    } else {
      unawaited(_take(found.first, found.sublist(1)));
    }
    // Looking up a number is not a question.
    if (named == null) {
      unawaited(keepQuestion(ref, question, found).catchError((Object _) {}));
    }
  }

  /// An answer needs the room of the keyboard.
  void _closeKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

  /// Opens the book of an article. The open one goes back first, and the shelf
  /// shows the place of the new one.
  Future<void> _take(String number, [List<String> also = const []]) async {
    _closeKeyboard();
    final take = ++_takes;
    bool over() => !mounted || take != _takes;
    final still = MediaQuery.disableAnimationsOf(context);
    final online = ref.read(onlineStatusProvider).value ?? true;
    if (number == _book && _out && _coming.isCompleted) {
      setState(() {
        _also = also;
        _noMatch = false;
      });
      _scrollTo(online ? _shelfPlace : _composer, still: still);
      return;
    }
    if (_book != null && _out && !still && online) {
      await _going.forward(from: 0);
      if (over()) return;
    }
    setState(() {
      _book = number;
      _also = also;
      _noMatch = false;
      _page = 0;
      _out = still || !online;
      _from = null;
      _going.value = 0;
      _coming.value = _out ? 1 : 0;
    });
    // The place of the book on the sheet is known after this frame.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || over()) return;
    if (!online) {
      _scrollTo(_composer, still: still);
      return;
    }
    final index = await _showOnShelf(number);
    if (index == null || over()) return;
    if (!still) {
      setState(() {
        _from = _place(index);
        _out = true;
      });
      unawaited(_coming.forward(from: 0));
    }
    _scrollTo(_shelfPlace, still: still);
  }

  /// Scrolls the shelf to the book of an article, unless it can be seen.
  /// Returns its place on the shelf, or null when it is not there.
  Future<int?> _showOnShelf(String number) async {
    final articles = ref.read(rightsArticlesProvider).value ?? const [];
    final index = articles.indexWhere((article) => article.no == number);
    if (index < 0 || !_shelf.hasClients) return null;
    final to = Bookshelf.scrollFor(context, index, _shelf.position);
    if (to != null) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _shelf.jumpTo(to);
      } else {
        await _shelf.animateTo(
          to,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    }
    return index;
  }

  /// From the middle of the closed book on the sheet to the middle of its place
  /// on the shelf. Both scroll together.
  Offset? _place(int index) {
    final shelf = _shelfPlace.currentContext?.findRenderObject();
    final desk = _desk.currentContext?.findRenderObject();
    if (shelf is! RenderBox || desk is! RenderBox) return null;
    final along =
        pageMargin(context) -
        3 +
        (index + .5) * Bookshelf.pitch -
        _shelf.offset;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final place = shelf.localToGlobal(
      Offset(ltr ? along : shelf.size.width - along, Bookshelf.bookHeight / 2),
    );
    return place -
        desk.localToGlobal(
          Offset(
            desk.size.width * (BookLayout.onePage(context) ? .5 : .75),
            desk.size.height / 2,
          ),
        );
  }

  /// Brings a part of the page to its top.
  void _scrollTo(GlobalKey part, {required bool still}) {
    final box = part.currentContext?.findRenderObject();
    if (box is! RenderBox) return;
    final position = Scrollable.of(
      part.currentContext!,
      axis: Axis.vertical,
    ).position;
    final top = box.localToGlobal(Offset.zero).dy;
    final to = math.max(
      0.0,
      position.pixels + top - 30 - MediaQuery.paddingOf(context).top,
    );
    if (still) {
      position.jumpTo(math.min(to, position.maxScrollExtent));
    } else {
      unawaited(
        position.animateTo(
          math.min(to, position.maxScrollExtent),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        ),
      );
    }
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
    });
    if (words == null) return;
    _question.text = words;
    // Nobody has to press another button after speaking.
    _find();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final state = ref.watch(rightsArticlesProvider);
    final articles = state.value ?? const <RightsArticle>[];
    // Unknown counts as online.
    final online = ref.watch(onlineStatusProvider).value ?? true;
    final account = ref.watch(accountResolutionProvider);
    // Lawyers and administrators read here too, but look for no lawyer.
    final citizen =
        account is! AccountReady || account.account.role == AccountRole.citizen;
    RightsArticle? named(String? number) =>
        articles.where((article) => article.no == number).firstOrNull;

    final composer = _Composer(
      key: _composer,
      question: _question,
      listening: _listening,
      notice: switch (_notice) {
        _Notice.empty => text.rightsAskFirst,
        _Notice.noSpeech => text.rightsNoSpeech,
        null => null,
      },
      onSpeak: _speak,
      onFind: _find,
    );
    final shelf = Bookshelf(
      key: _shelfPlace,
      articles: articles,
      controller: _shelf,
      gone: _out ? _book : null,
      raised: _fits == null ? _also.toSet() : {_fits!},
      onTake: (article) => _take(article.no),
    );
    final title = ur ? 'حقوق پوچھیں' : 'Ask Rights';

    // What is there in place of the articles.
    final missing = state.isLoading
        ? _Loading(ur: ur)
        : state.hasError
        ? HaqEmptyState(
            title: ur ? 'حقوق لوڈ نہیں ہو سکے' : 'Rights could not be loaded',
            body: ur
                ? 'دوبارہ کوشش کریں۔'
                : 'Try again. Your device storage may be unavailable.',
            actionLabel: ur ? 'دوبارہ کوشش کریں' : 'Try again',
            onAction: () => ref.invalidate(rightsArticlesProvider),
          )
        : articles.isNotEmpty
        ? null
        : ref.watch(rightsAreDraftsProvider)
        ? HaqEmptyState(
            title: ur ? 'ابھی کوئی آرٹیکل نہیں' : 'No articles yet',
            body: ur
                ? 'حقوق کا مواد ابھی دستیاب نہیں۔'
                : 'Rights content is not available yet.',
          )
        : HaqEmptyState(
            title: ur
                ? 'ابھی کوئی جائزہ شدہ آرٹیکل نہیں'
                : 'No reviewed articles yet',
            body: ur
                ? 'آرٹیکل قانونی جائزے کے منتظر ہیں، اس لیے اس ورژن میں شامل نہیں۔'
                : 'The articles are waiting for legal review, so this version does not have them.',
          );
    final noMatch = Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Text(
            text.rightsNoMatch,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Text(text.rightsNoMatchHelp),
        ],
      ),
    );

    if (!online) {
      // Before the first question it is the article on arrest, as in the design.
      final shown = _noMatch
          ? const <RightsArticle>[]
          : [
              for (final number in [
                _book ?? (named('10') ?? articles.firstOrNull)?.no,
                ..._also,
              ])
                ?named(number),
            ];
      return EntryPage(
        title: title,
        head: PageHead(
          sheetAt: 196,
          object: const HeadObject('plug', size: 194, top: 35.4, end: 0),
          big: text.offlineTitle,
          bigSize: 22,
        ),
        chip: HaqChip(text.offlineChip),
        bottomNavigationBar: const CitizenNavigation(selectedIndex: 0),
        children: [
          const HaqOfflineBanner(),
          const HaqLine(),
          composer,
          ?missing,
          if (_noMatch && missing == null) noMatch,
          for (final article in shown)
            StoredArticle(key: ValueKey(article.no), article: article),
          if (citizen)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                FilledButton(
                  style: haqKey(context).copyWith(
                    minimumSize: const WidgetStatePropertyAll(Size(48, 54)),
                  ),
                  onPressed: null,
                  child: Text(
                    text.offlineFindLawyer,
                    textAlign: TextAlign.center,
                  ),
                ),
                Text(
                  text.offlineSync,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall!
                      .copyWith(color: HaqPalette.of(context).mute),
                ),
              ],
            ),
          HaqSection(
            title: text.offlineWorks,
            child: _Lines(works: true, [
              text.offlineWorksArticles,
              text.offlineWorksGuide,
              text.offlineWorksHistory,
            ]),
          ),
          HaqSection(
            title: text.offlineNeeds,
            child: _Lines(works: false, [
              text.offlineNeedsLawyers,
              text.offlineNeedsUpdates,
            ]),
          ),
          if (articles.isNotEmpty) ...[
            _BrowseTitle(text.rightsBrowse),
            FullWidth(child: shelf),
          ],
        ],
      );
    }

    final open = named(_book);
    return EntryPage(
      title: title,
      head: const PageHead(tone: FieldTone.mint),
      top: _MintTop(
        title: title,
        composer: composer,
        shelf: articles.isEmpty ? null : shelf,
      ),
      gap: 16,
      bottomNavigationBar: const CitizenNavigation(selectedIndex: 0),
      children: [
        ?missing,
        if (missing == null) ...[
          if (_noMatch) noMatch,
          FullWidth(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: open == null
                      ? const _EmptyDesk()
                      : LayoutBuilder(
                          builder: (context, box) => _OpenBook(
                            // Each article is read from its first page.
                            key: ValueKey(open.no),
                            desk: _desk,
                            article: open,
                            layout: BookLayout.of(context, open, box.maxWidth),
                            page: _page,
                            also: _also,
                            coming: _coming,
                            going: _going,
                            from: _from,
                            onTurn: (page) => setState(() => _page = page),
                            onTake: _take,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The part of the page above the sheet: the way to the Emergency Guide, the
/// question and the books.
class _MintTop extends StatelessWidget {
  const _MintTop({
    required this.title,
    required this.composer,
    required this.shelf,
  });
  final String title;
  final Widget composer;

  /// Null when there are no articles.
  final Widget? shelf;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    final texts = Theme.of(context).textTheme;
    final media = MediaQuery.of(context);
    final side = pageMargin(context);
    final scale = media.textScaler.scale(16) / 16;
    final question = texts.headlineSmall!
        .copyWith(color: p.ink)
        .apply(fontSizeDelta: 2);
    // The lens gets smaller with larger letters, and leaves before they have
    // no room.
    var lens = scale >= 1.6
        ? 0.0
        : 114 *
              (1 - math.max(0, scale - 1) * .8) *
              math.min(1, media.size.width / 390);
    // A little smaller still where the question then stays on one line.
    final beside =
        media.size.width -
        2 * side +
        2 -
        textSize(context, text.rightsAsk, question).line;
    if (beside < lens && beside > lens * .8) lens = beside;
    Widget margin(Widget child) => Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: child,
    );
    return AnnotatedRegion(
      value: signsOn(context, FieldTone.mint),
      child: OnField(
        tone: FieldTone.mint,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: p.mint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: media.padding.top),
                  FieldRow(
                    title: title,
                    tone: FieldTone.mint,
                    wordmark: true,
                    chip: const AppLanguagePill(),
                    profile: const CitizenButtons(),
                  ),
                  const SizedBox(height: 10),
                  margin(const _EmergencyKey()),
                  const SizedBox(height: 25),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 15,
                        children: [
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: side,
                              end: side + math.max(0, lens - 10),
                            ),
                            child: Text(text.rightsAsk, style: question),
                          ),
                          margin(composer),
                        ],
                      ),
                      if (lens > 0)
                        PositionedDirectional(
                          end: side - 6,
                          top: 65 - lens,
                          child: IgnorePointer(
                            child: HaqPicture('lens', size: lens),
                          ),
                        ),
                    ],
                  ),
                  if (shelf case final shelf?) ...[
                    const SizedBox(height: 17),
                    margin(_BrowseTitle(text.rightsBrowse)),
                    const SizedBox(height: 18),
                    shelf,
                  ] else
                    const SizedBox(height: 24),
                ],
              ),
            ),
            // The shelf lies a little over the sheet.
            Container(
              height: 16,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [p.sheetTop, p.sheet],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrowseTitle extends StatelessWidget {
  const _BrowseTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleSmall!
        .copyWith(
          color: HaqPalette.of(context).inkSoft,
          fontWeight: FontWeight.w700,
        )
        .apply(fontSizeDelta: -1.5),
  );
}

/// The field for the question with the microphone in it, and its button.
class _Composer extends StatelessWidget {
  const _Composer({
    super.key,
    required this.question,
    required this.listening,
    required this.notice,
    required this.onSpeak,
    required this.onFind,
  });
  final TextEditingController question;
  final bool listening;

  /// What is wrong with the question.
  final String? notice;
  final VoidCallback onSpeak;
  final VoidCallback onFind;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    return SeenWhileTyping(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: text.rightsQuestion,
            child: TextField(
              enableIMEPersonalizedLearning: false,
              controller: question,
              minLines: 1,
              maxLines: 4,
              maxLength: 4000,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onFind(),
              style: Theme.of(context).textTheme.bodyLarge!
                  .apply(fontSizeDelta: -1),
              decoration: InputDecoration(
                hintText: text.rightsHint,
                counterText: '',
                contentPadding: const EdgeInsetsDirectional.fromSTEB(
                  15,
                  15,
                  6,
                  15,
                ),
                suffixIconConstraints: const BoxConstraints(minHeight: 54),
                suffixIcon: Padding(
                  // The thickness of the button below, and its room to tap at
                  // the side.
                  padding: const EdgeInsetsDirectional.only(end: 5, bottom: 4),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: IconButton(
                      tooltip: text.rightsSpeak,
                      onPressed: listening ? null : onSpeak,
                      style:
                          haqKey(
                            context,
                            kind: listening ? KeyKind.danger : KeyKind.quiet,
                            size: KeySize.small,
                            padding: EdgeInsets.zero,
                          ).copyWith(
                            fixedSize: const WidgetStatePropertyAll(
                              Size(46, 41),
                            ),
                            minimumSize: const WidgetStatePropertyAll(
                              Size(46, 41),
                            ),
                          ),
                      icon: const Icon(HaqIcons.mic, size: 23),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (notice case final notice?)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  notice,
                  style: Theme.of(context).textTheme.bodySmall!
                      .copyWith(color: p.redText, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onFind,
            child: Text(text.rightsFind, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

/// The way to the Emergency Guide, above everything else.
class _EmergencyKey extends StatelessWidget {
  const _EmergencyKey();

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final alarm = scale >= 1.6 ? 0.0 : 82.0;
    return MergeSemantics(
      child: Semantics(
        hint: text.rightsEmergencyOpens,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            FilledButton(
              onPressed: () => context.go(citizenEmergencyPath),
              style:
                  haqKey(
                    context,
                    kind: KeyKind.danger,
                    size: KeySize.large,
                    // The label brings some room above and below.
                    padding: EdgeInsetsDirectional.fromSTEB(
                      alarm + (alarm == 0 ? 18 : 10),
                      5,
                      14,
                      5,
                    ),
                  ).copyWith(
                    minimumSize: const WidgetStatePropertyAll(
                      Size(double.infinity, 62),
                    ),
                  ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      text.rightsEmergency,
                      textAlign: TextAlign.start,
                      style: Theme.of(context).textTheme.labelLarge!
                          .copyWith(color: Colors.white)
                          .apply(fontSizeDelta: -.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(HaqIcons.forward, size: 18),
                ],
              ),
            ),
            if (alarm > 0)
              PositionedDirectional(
                start: 0,
                bottom: -1,
                child: IgnorePointer(child: HaqPicture('alarm', size: alarm)),
              ),
          ],
        ),
      ),
    );
  }
}

/// What lies on the sheet before the first question.
class _EmptyDesk extends StatelessWidget {
  const _EmptyDesk();

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return CustomPaint(
      painter: _PadPainter(p),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 236),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 30),
          child: Text(
            AppLocalizations.of(context).rightsShelfEmpty,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall!
                .copyWith(color: p.green, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

/// A pressed-in pad.
class _PadPainter extends CustomPainter {
  const _PadPainter(this.p);
  final HaqPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(18),
    );
    canvas
      ..drawRRect(box, Paint()..color = p.pill)
      ..save()
      ..clipRRect(box);
    paintSunk(canvas, box, p.shade.withValues(alpha: .2), from: 3, soft: 7);
    canvas
      ..restore()
      ..drawRRect(
        box.deflate(.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = p.edge,
      );
  }

  @override
  bool shouldRepaint(_PadPainter old) => old.p != p;
}

/// The book and everything about its article under it.
class _OpenBook extends ConsumerStatefulWidget {
  const _OpenBook({
    super.key,
    required this.desk,
    required this.article,
    required this.layout,
    required this.page,
    required this.also,
    required this.coming,
    required this.going,
    required this.from,
    required this.onTurn,
    required this.onTake,
  });
  final GlobalKey desk;
  final RightsArticle article;
  final BookLayout layout;
  final int page;
  final List<String> also;
  final Animation<double> coming;
  final Animation<double> going;
  final Offset? from;
  final ValueChanged<int> onTurn;
  final ValueChanged<String> onTake;

  @override
  ConsumerState<_OpenBook> createState() => _OpenBookState();
}

class _OpenBookState extends ConsumerState<_OpenBook> {
  /// A new Listen button each time, so that reading ends when the sheet opens.
  int _opened = 0;

  void _openArticle() {
    setState(() => _opened++);
    showArticleSheet(context, ref, widget.article);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    final ur = isUrduContext(context);
    final article = widget.article;
    final reviewed = isReviewed(article, ref.watch(articleReviewsProvider));
    final count = widget.layout.pages.length;
    final page = math.min(widget.page, count - 1);
    final small = Theme.of(context).textTheme.labelSmall!
        .copyWith(color: p.mute, fontWeight: FontWeight.w400);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RightsBook(
          key: widget.desk,
          article: article,
          layout: widget.layout,
          page: page,
          onTurn: widget.onTurn,
          coming: widget.coming,
          going: widget.going,
          from: widget.from,
        ),
        // Room for the ribbon.
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 8,
                children: [
                  ListenButton(
                    key: ValueKey(_opened),
                    article: article,
                    ur: ur,
                  ),
                  if (count > 1)
                    _Turner(page: page, count: count, onTurn: widget.onTurn),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Text(
                      reviewed ? text.rightsReviewed : text.rightsNotReviewed,
                      style: small,
                    ),
                  ),
                  if (widget.also.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(text.rightsAlso, style: small),
                        for (final number in widget.also)
                          TextButton(
                            onPressed: () => widget.onTake(number),
                            style: TextButton.styleFrom(
                              minimumSize: const Size.square(48),
                              padding: EdgeInsets.zero,
                            ),
                            child: Text(number),
                          ),
                      ],
                    ),
                ],
              ),
              HaqLinkRow(
                icon: HaqIcons.book,
                label: text.rightsFullArticle,
                detail: text.rightsConstitution,
                green: true,
                onTap: _openArticle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "1 of 2" with an arrow on both sides. As the book, it is the same in Urdu.
class _Turner extends StatelessWidget {
  const _Turner({
    required this.page,
    required this.count,
    required this.onTurn,
  });
  final int page;
  final int count;
  final ValueChanged<int> onTurn;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    Widget arrow(IconData icon, String label, int to) => IconButton(
      tooltip: label,
      onPressed: to < 0 || to >= count ? null : () => onTurn(to),
      style:
          haqKey(
            context,
            kind: KeyKind.quiet,
            size: KeySize.small,
            padding: EdgeInsets.zero,
          ).copyWith(
            fixedSize: const WidgetStatePropertyAll(Size(46, 42)),
            minimumSize: const WidgetStatePropertyAll(Size(46, 42)),
          ),
      icon: Icon(icon, size: 24),
    );
    return Row(
      textDirection: TextDirection.ltr,
      mainAxisSize: MainAxisSize.min,
      spacing: 7,
      children: [
        arrow(HaqIcons.back, text.rightsPreviousPage, page - 1),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48),
          child: Semantics(
            liveRegion: true,
            child: Text(
              text.rightsPage(page + 1, count),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium!
                  .copyWith(color: HaqPalette.of(context).inkSoft),
            ),
          ),
        ),
        arrow(HaqIcons.forward, text.rightsNextPage, page + 1),
      ],
    );
  }
}

/// What works without internet, with ticks, and what does not, with dashes.
class _Lines extends StatelessWidget {
  const _Lines(this.lines, {required this.works});
  final List<String> lines;
  final bool works;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!;
    return Column(
      spacing: 9,
      children: [
        for (final line in lines)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 11,
            children: [
              SizedBox(
                width: 20,
                height:
                    MediaQuery.textScalerOf(context).scale(style.fontSize!) *
                    style.height!,
                child: Center(
                  child: works
                      ? Icon(
                          HaqIcons.tick,
                          size: 20,
                          color: HaqPalette.of(context).green,
                        )
                      : const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xFF8CA096),
                            borderRadius: BorderRadius.all(Radius.circular(2)),
                          ),
                          child: SizedBox(width: 14, height: 3),
                        ),
                ),
              ),
              Expanded(child: Text(line, style: style)),
            ],
          ),
      ],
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
