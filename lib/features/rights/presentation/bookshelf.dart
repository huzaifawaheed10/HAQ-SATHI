import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/haq_spine.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/rights_article.dart';

/// All articles as law books beside each other on a rail of brass. The shelf is
/// as wide as the screen and scrolls sideways.
class Bookshelf extends StatelessWidget {
  const Bookshelf({
    super.key,
    required this.articles,
    required this.onTake,
    this.controller,
    this.gone,
    this.raised = const {},
  });

  final List<RightsArticle> articles;
  final ValueChanged<RightsArticle> onTake;
  final ScrollController? controller;

  /// The number of the book that lies open below.
  final String? gone;

  /// The numbers of the books that look out of the shelf.
  final Set<String> raised;

  static const bookHeight = 152.0;

  /// From one book to the next. The books are 42 dp wide, with room for a
  /// finger.
  static const pitch = 48.0;
  static const _rail = 8.0;

  /// The edge of the books and not of their room is where a text begins.
  static double _margin(BuildContext context) => pageMargin(context) - 3;

  /// How far the shelf has to be scrolled for a book. Null when all of it can
  /// be seen already.
  static double? scrollFor(
    BuildContext context,
    int index,
    ScrollPosition position,
  ) {
    final start = _margin(context) + index * pitch;
    if (start >= position.pixels &&
        start + pitch <= position.pixels + position.viewportDimension) {
      return null;
    }
    return (start + pitch / 2 - position.viewportDimension / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    // The rail lies over the feet of the books.
    height: bookHeight + _rail - 2,
    child: Stack(
      children: [
        Positioned.fill(
          bottom: _rail - 2,
          child: SingleChildScrollView(
            controller: controller,
            scrollDirection: Axis.horizontal,
            // A raised book is a little higher than the shelf.
            clipBehavior: Clip.none,
            padding: EdgeInsets.symmetric(horizontal: _margin(context)),
            child: Row(
              children: [
                for (final article in articles)
                  ShelfBook(
                    article: article,
                    gone: article.no == gone,
                    raised: raised.contains(article.no),
                    onTap: () => onTake(article),
                  ),
              ],
            ),
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _rail,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFF6E2A9),
                  Color(0xFFD5A548),
                  Color(0xFF94691F),
                  Color(0xFF6E4C14),
                ],
                stops: [0, .32, .78, 1],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// One book on the shelf, a button that opens it.
class ShelfBook extends StatelessWidget {
  const ShelfBook({
    super.key,
    required this.article,
    required this.gone,
    required this.raised,
    required this.onTap,
  });

  final RightsArticle article;
  final bool gone;
  final bool raised;
  final VoidCallback onTap;

  static const _bright = ColorFilter.matrix([
    1.3, 0, 0, 0, 0, //
    0, 1.3, 0, 0, 0, //
    0, 0, 1.3, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    final up = raised && !gone;
    Widget spine = HaqSpine(article.no);
    if (gone) {
      spine = HaqSpine.gone(article.no);
    } else if (up) {
      spine = ColorFiltered(colorFilter: _bright, child: spine);
    }
    return SizedBox(
      width: Bookshelf.pitch,
      height: Bookshelf.bookHeight,
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: gone,
          label: AppLocalizations.of(context)
              .rightsBook(article.no, article.title),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(6),
              child: ExcludeSemantics(
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: up ? -14 : 0),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: const Cubic(.2, .9, .3, 1.25),
                    builder: (_, high, child) => Transform.translate(
                      offset: Offset(0, high),
                      child: child,
                    ),
                    child: spine,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
