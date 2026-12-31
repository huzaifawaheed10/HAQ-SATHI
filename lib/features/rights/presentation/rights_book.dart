import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart' show isUrduContext;
import '../domain/book_pages.dart';
import '../domain/rights_article.dart';

/// Where the texts of an article stand in a book of a certain width.
final class BookLayout {
  const BookLayout._({
    required this.width,
    required this.height,
    required this.single,
    required this.pages,
  });

  /// Two pages side by side, or one that fills the book where two are too
  /// narrow to read: with large letters and on small phones.
  factory BookLayout.of(
    BuildContext context,
    RightsArticle article,
    double width,
  ) {
    final media = MediaQuery.of(context);
    final scale = media.textScaler.scale(14) / 14;
    final single = onePage(context);
    final text = (single ? width : width / 2) - _outside - _fold;
    final most = 320 * (single ? scale.clamp(1, 1.45) : 1);

    double heightOf(String words, TextStyle style, bool urdu) {
      final painter = TextPainter(
        text: TextSpan(text: words, style: style),
        textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
        textScaler: media.textScaler,
        locale: _locale(urdu),
      )..layout(maxWidth: text);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final styles = _BookStyles(media.boldText);
    final number = heightOf('Article ${article.no}', styles.number, false);
    final title =
        _aboveTitle +
        heightOf(article.title, styles.title, false) +
        _belowTitle;
    final numberUrdu = heightOf(
      'آرٹیکل ${article.no}',
      styles.numberUrdu,
      true,
    );
    final left = most - _english.vertical - number;
    final right = most - _urdu.vertical - numberUrdu;
    final english = BookText(
      article.simpleEn,
      heightOf: (part) => heightOf(part, styles.text, false),
      first: left - title,
      next: left,
    );
    final urdu = BookText(
      article.simpleUr,
      heightOf: (part) => heightOf(part, styles.textUrdu, true),
      first: right,
      next: right,
    );
    final pages = single
        ? BookPages.oneByOne(english, urdu, urduFirst: isUrduContext(context))
        : BookPages.sideBySide(english, urdu);
    // As high as its longest page, so nothing jumps when a page is turned.
    var height = 236.0;
    for (final page in pages) {
      if (page.english case final words?) {
        height = math.max(
          height,
          _english.vertical +
              number +
              (page.first ? title : 0) +
              english.heightOf(words),
        );
      }
      if (page.urdu case final words?) {
        height = math.max(
          height,
          _urdu.vertical + numberUrdu + urdu.heightOf(words),
        );
      }
    }
    return BookLayout._(
      width: width,
      height: height.ceilToDouble(),
      single: single,
      pages: pages,
    );
  }

  /// Whether two pages side by side would be too narrow.
  static bool onePage(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(14) > 14 * 1.3 ||
      MediaQuery.sizeOf(context).width < 340;

  final double width;
  final double height;

  /// Whether one page fills the book.
  final bool single;
  final List<BookPage> pages;

  static const _outside = 29.0;
  static const _fold = 11.0;
  static const _aboveTitle = 2.0;
  static const _belowTitle = 7.0;
  static const _english = EdgeInsets.fromLTRB(_outside, 25, _fold, 22);
  static const _urdu = EdgeInsets.fromLTRB(_fold, 21, _outside, 20);
}

Locale _locale(bool urdu) => Locale(urdu ? 'ur' : 'en');

/// The letters on the paper. They are dark in dark mode too.
final class _BookStyles {
  const _BookStyles(this.bold);

  /// Whether the phone asks for bold letters everywhere.
  final bool bold;

  static const _ink = Color(0xFF2B2618);
  static const _brown = Color(0xFF765013);

  TextStyle _style(
    String font,
    double size,
    double line,
    FontWeight weight,
    Color color, [
    double? spacing,
  ]) => TextStyle(
    inherit: false,
    textBaseline: TextBaseline.alphabetic,
    fontFamily: font,
    fontSize: size,
    height: line / size,
    fontWeight: bold && weight.value < 700 ? FontWeight.w700 : weight,
    letterSpacing: spacing,
    color: color,
  );

  TextStyle get number => _style('Inter', 12.5, 17, FontWeight.w700, _brown);
  TextStyle get title => _style(
    'PlusJakartaSans',
    15.5,
    19.5,
    FontWeight.w800,
    HaqPalette.accent,
    -.155,
  );
  TextStyle get text => _style('Inter', 14, 19.5, FontWeight.w500, _ink);
  TextStyle get numberUrdu =>
      _style('NotoNastaliqUrdu', 14, 28, FontWeight.w600, _brown);
  TextStyle get textUrdu =>
      _style('NotoNastaliqUrdu', 16, 31, FontWeight.w500, _ink);
}

/// The open book of an article: English on the left page, Urdu on the right
/// one, in both languages of the app. It comes out of the shelf, turns its
/// cover to the reader and opens; [coming] and [going] say how far it is.
class RightsBook extends StatefulWidget {
  const RightsBook({
    super.key,
    required this.article,
    required this.layout,
    required this.page,
    required this.onTurn,
    this.coming = kAlwaysCompleteAnimation,
    this.going = kAlwaysDismissedAnimation,
    this.from,
  });

  final RightsArticle article;
  final BookLayout layout;

  /// Which of the pages of the [layout] is open.
  final int page;

  /// Asks for another page, after a tap or a swipe.
  final ValueChanged<int> onTurn;

  /// From the shelf to the open book, in [comingTime].
  final Animation<double> coming;

  /// Back again, before another book comes, in [goingTime].
  final Animation<double> going;

  /// From the middle of the closed book on the sheet to the middle of its place
  /// on the shelf. Null while that is not known.
  final Offset? from;

  static const comingTime = Duration(milliseconds: 1500);
  static const goingTime = Duration(milliseconds: 230);
  static const turningTime = Duration(milliseconds: 620);

  /// The cover, while it can be seen.
  static const cover = Key('cover of the book');

  @override
  State<RightsBook> createState() => _RightsBookState();
}

class _RightsBookState extends State<RightsBook>
    with SingleTickerProviderStateMixin {
  /// From the page [_low] to the one after it.
  late final _turning = AnimationController(
    vsync: this,
    duration: RightsBook.turningTime,
  )..addStatusListener((_) => setState(() {}));

  /// The two pages of the sheet of paper that is turning.
  int _low = 0;
  int _high = 0;

  static const _smooth = Cubic(.45, 0, .35, 1);

  BookLayout get _layout => widget.layout;
  double get _half => _layout.single ? _layout.width : _layout.width / 2;

  @override
  void didUpdateWidget(RightsBook old) {
    super.didUpdateWidget(old);
    if (old.article.no != widget.article.no ||
        old.layout.pages.length != _layout.pages.length) {
      _turning.stop();
      _low = _high = widget.page;
    } else if (old.page != widget.page &&
        !MediaQuery.disableAnimationsOf(context)) {
      _low = math.min(old.page, widget.page);
      _high = math.max(old.page, widget.page);
      if (widget.page > old.page) {
        _turning.forward(from: 0);
      } else {
        _turning.reverse(from: 1);
      }
    }
  }

  @override
  void dispose() {
    _turning.dispose();
    super.dispose();
  }

  void _turn(int by) {
    final page = widget.page + by;
    if (_turning.isAnimating || page < 0 || page >= _layout.pages.length) {
      return;
    }
    widget.onTurn(page);
  }

  double _dragged = 0;

  @override
  Widget build(BuildContext context) {
    // Under the book are buttons that do the same.
    return GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTapUp: (tap) {
        if (_layout.single || tap.localPosition.dx > _half) _turn(1);
      },
      onHorizontalDragStart: (_) => _dragged = 0,
      onHorizontalDragUpdate: (drag) => _dragged += drag.delta.dx,
      onHorizontalDragEnd: (_) {
        if (_dragged.abs() > 45) _turn(_dragged < 0 ? 1 : -1);
      },
      child: SizedBox(
        width: _layout.width,
        height: _layout.height,
        child: AnimatedBuilder(
          animation: Listenable.merge([widget.coming, widget.going, _turning]),
          builder: (context, _) => _moved(_open(context)),
        ),
      ),
    );
  }

  /// The milliseconds since the book left the shelf.
  double get _time =>
      widget.coming.value * RightsBook.comingTime.inMilliseconds;

  /// How far [time] is between [from] and [to].
  static double _between(double time, double from, double to, [Curve? curve]) {
    final part = ((time - from) / (to - from)).clamp(0.0, 1.0);
    return curve == null ? part : curve.transform(part);
  }

  /// The whole book on its way from the shelf, or back to it.
  Widget _moved(Widget book) {
    final gone = widget.going.value;
    if (gone > 0) {
      final part = Curves.easeIn.transform(gone);
      return Opacity(
        opacity: 1 - part,
        child: Transform.translate(
          offset: Offset(0, -150 * part),
          child: Transform.scale(scale: 1 - .5 * part, child: book),
        ),
      );
    }
    final time = _time;
    if (time >= RightsBook.comingTime.inMilliseconds) return book;
    final from = widget.from;
    if (from == null) return Opacity(opacity: 0, child: book);
    // It rises, comes down to the sheet and grows, and moves aside while it
    // opens. Closed, it lies where the right page will be; then the middle of
    // that page is in the middle of the desk.
    final rises = _between(time, 0, 200);
    final comes = _between(time, 200, 680, const Cubic(.35, 0, .2, 1));
    final opens = _between(time, 760, 1500, _smooth);
    final aside = _layout.single ? 0.0 : -_layout.width / 4;
    final small = 152 / _layout.height;
    return Transform.translate(
      offset: Offset.lerp(
        from - Offset(0, 34 * rises),
        Offset(aside * (1 - opens), 0),
        comes,
      )!,
      child: Transform.scale(
        scale: small + (1 - small) * comes,
        alignment: Alignment(_layout.single ? 0 : .5, 0),
        child: book,
      ),
    );
  }

  Widget _open(BuildContext context) {
    final pages = _layout.pages;
    final page = pages[math.min(widget.page, pages.length - 1)];
    final time = _time;

    if (time < RightsBook.comingTime.inMilliseconds) {
      final cover = _Cover(
        key: RightsBook.cover,
        number: widget.article.no,
        size: Size(_half, _layout.height),
      );
      // First only the cover, seen from its edge.
      if (time < 760) {
        final turned =
            -75 * (1 - _between(time, 180, 660, const Cubic(.35, 0, .3, 1)));
        return _on(
          right: Transform(
            alignment: Alignment.center,
            transform: _turned(turned * math.pi / 180),
            child: cover,
          ),
        );
      }
      final opens = _between(time, 760, 1500, _smooth);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          _on(
            right: _paper(
              context,
              page,
              right: true,
              shade: 1 - _between(time, 820, 1500),
            ),
          ),
          _sheet(
            angle: -math.pi * opens,
            right: cover,
            left: _layout.single ? null : _paper(context, page, right: false),
          ),
        ],
      );
    }

    if (_turning.isAnimating && _high < pages.length) {
      final (low, high) = (pages[_low], pages[_high]);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          _on(
            left: _layout.single ? null : _paper(context, low, right: false),
            right: _paper(context, high, right: true),
          ),
          _sheet(
            angle: -math.pi * _smooth.transform(_turning.value),
            right: _paper(context, low, right: true, cut: true),
            left: _layout.single
                ? null
                : _paper(context, high, right: false, cut: true),
          ),
        ],
      );
    }
    return _on(
      left: _layout.single ? null : _paper(context, page, right: false),
      right: _paper(context, page, right: true),
    );
  }

  /// The two halves of the book at their places.
  Widget _on({Widget? left, Widget? right}) => Stack(
    clipBehavior: Clip.none,
    children: [
      if (left != null) Positioned(left: 0, top: 0, child: left),
      if (right != null)
        Positioned(left: _layout.width - _half, top: 0, child: right),
    ],
  );

  /// Something that turns around the fold, from the right half, at 0, to the
  /// left one, at -180 degrees, towards the reader.
  Widget _sheet({
    required double angle,
    required Widget right,
    required Widget? left,
  }) {
    final fold = _layout.width - _half;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (angle > -math.pi / 2)
          Positioned(
            left: fold,
            top: 0,
            child: Transform(
              alignment: Alignment.centerLeft,
              transform: _turned(angle),
              child: right,
            ),
          )
        else if (left != null)
          Positioned(
            left: fold - _half,
            top: 0,
            child: Transform(
              alignment: Alignment.centerRight,
              transform: _turned(angle + math.pi),
              child: left,
            ),
          ),
      ],
    );
  }

  /// Around an upright line, seen from 1300 dp away.
  static Matrix4 _turned(double angle) => Matrix4.identity()
    ..setEntry(3, 2, -1 / 1300)
    ..rotateY(angle);

  /// One half of the open book with its text. [cut] is the paper alone, without
  /// the cover around it.
  Widget _paper(
    BuildContext context,
    BookPage page, {
    required bool right,
    bool cut = false,
    double shade = 0,
  }) {
    final paper = _Paper(
      right: right,
      size: Size(_half, _layout.height),
      shade: shade,
      child: _words(context, page, right: right),
    );
    if (!cut) return paper;
    return ClipRect(
      clipper: _PaperAlone(right: right),
      child: paper,
    );
  }

  Widget _words(BuildContext context, BookPage page, {required bool right}) {
    final styles = _BookStyles(MediaQuery.boldTextOf(context));
    final no = widget.article.no;
    final urdu = _layout.single ? page.urdu != null : right;
    final words = urdu ? page.urdu : page.english;
    if (words == null || words.isEmpty) return const SizedBox.shrink();
    Widget text(String words, TextStyle style) => Text(
      words,
      style: style,
      locale: _locale(urdu),
      textAlign: TextAlign.start,
      textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
    );
    // On a page alone the fold is on the left for both languages.
    final margins = urdu ? BookLayout._urdu : BookLayout._english;
    return Padding(
      padding: _layout.single ? margins.copyWith(left: 20, right: 20) : margins,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          text(
            urdu ? 'آرٹیکل $no' : 'Article $no',
            urdu ? styles.numberUrdu : styles.number,
          ),
          if (page.first && !urdu)
            Padding(
              padding: const EdgeInsets.only(
                top: BookLayout._aboveTitle,
                bottom: BookLayout._belowTitle,
              ),
              child: text(widget.article.title, styles.title),
            ),
          text(words, urdu ? styles.textUrdu : styles.text),
        ],
      ),
    );
  }
}

/// Half of the picture of the open book, as high as its text needs. Its frame
/// keeps its size. The ribbon hangs out below.
class _Paper extends StatelessWidget {
  const _Paper({
    required this.right,
    required this.size,
    required this.shade,
    required this.child,
  });
  final bool right;
  final Size size;

  /// Of the cover that is still over it, from 0 to 1.
  final double shade;
  final Widget child;

  static const _ribbon = 16.0;

  /// The picture is drawn at a third of its size.
  static const _frame = Rect.fromLTRB(31, 27, 1086 / 3 - 31, 783 / 3 - 40);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size.width,
    height: size.height + _ribbon,
    child: Stack(
      children: [
        Positioned(
          left: right ? 0 : 6,
          right: right ? 6 : 0,
          top: 10,
          bottom: _ribbon + 6,
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: HaqPalette.of(context).shade.withValues(alpha: .3),
                  offset: const Offset(0, 8),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: right ? null : 0,
          right: right ? 0 : null,
          top: 0,
          bottom: 0,
          width: size.width * 2,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: ExactAssetImage('assets/images/spread.webp', scale: 3),
                centerSlice: _frame,
              ),
            ),
          ),
        ),
        Positioned(left: 0, right: 0, top: 0, child: child),
        if (shade > 0)
          Positioned(
            left: 0,
            right: 20,
            top: 8,
            bottom: _ribbon + 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF3C2A0C).withValues(alpha: .55 * shade),
                    const Color(0x003C2A0C),
                  ],
                  stops: const [0, .75],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Leaves the cover of the book and its ribbon out.
class _PaperAlone extends CustomClipper<Rect> {
  const _PaperAlone({required this.right});
  final bool right;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    right ? 0 : 15,
    7,
    size.width - (right ? 15 : 0),
    size.height - 24,
  );

  @override
  bool shouldReclip(_PaperAlone old) => old.right != right;
}

/// The closed book from the front, with the number of its article in gold.
class _Cover extends StatelessWidget {
  const _Cover({super.key, required this.number, required this.size});
  final String number;
  final Size size;

  static const _scale = 3.07;
  static const _frame = Rect.fromLTRB(
    38,
    36,
    560 / _scale - 34,
    771 / _scale - 36,
  );

  static const _letters = TextStyle(
    inherit: false,
    textBaseline: TextBaseline.alphabetic,
    fontFamily: 'PlusJakartaSans',
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w800,
    color: HaqPalette.goldLetters,
    shadows: [
      Shadow(color: Color(0x99000000), offset: Offset(0, 1), blurRadius: 1),
    ],
  );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.fromSize(
      size: size,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: ExactAssetImage('assets/images/cover.webp', scale: _scale),
            centerSlice: _frame,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 24, bottom: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Article',
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                textScaler: TextScaler.noScaling,
                style: _letters,
              ),
              Text(
                number,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                textScaler: TextScaler.noScaling,
                style: _letters.copyWith(
                  fontSize: 50,
                  height: 56 / 50,
                  letterSpacing: -1,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
