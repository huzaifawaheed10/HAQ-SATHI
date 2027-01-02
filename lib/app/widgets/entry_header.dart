import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/text/text_size.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/haq_palette.dart';
import 'haq_picture.dart';
import 'peshawar.dart';

export '../../core/theme/haq_palette.dart';
export 'peshawar.dart' show HeadScene;

/// The colour of the field at the top of a page. Red things never stand on
/// green, so the pages that have some are [mint] or [pill].
enum FieldTone {
  green,
  red,
  mint,
  pill;

  bool get isDark => this == green || this == red;

  Color ink(HaqPalette p) => isDark ? Colors.white : p.ink;
}

/// Tells the parts that stand in the coloured field that they do. They look a
/// little different there.
class OnField extends InheritedWidget {
  const OnField({super.key, required this.tone, required super.child});
  final FieldTone tone;

  static FieldTone? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OnField>()?.tone;

  @override
  bool updateShouldNotify(OnField old) => old.tone != tone;
}

/// Tells the rows of a page with a lot to show that they are closer together.
class LongPage extends InheritedWidget {
  const LongPage({super.key, required this.long, required super.child});
  final bool long;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LongPage>()?.long ?? false;

  @override
  bool updateShouldNotify(LongPage old) => old.long != long;
}

/// The thing that stands on the edge of the sheet and shows what a page is
/// for. The numbers are those of the design, for a page 390 dp wide.
class HeadObject {
  const HeadObject(
    this.picture, {
    required this.size,
    required this.top,
    this.end = 4,
    this.air = 0,
  }) : centered = false;

  const HeadObject.centered(
    this.picture, {
    required this.size,
    required this.top,
  }) : centered = true,
       end = 0,
       air = 0;

  /// The name of its file in assets/images.
  final String picture;
  final double size;

  /// From the status bar down to the picture.
  final double top;

  /// From the picture to the edge of the page.
  final double end;

  /// How much of the picture, at its start, is empty. Text may stand there.
  final double air;
  final bool centered;
}

/// What the coloured field at the top of a page shows under its title.
class PageHead {
  const PageHead({
    this.tone = FieldTone.green,
    this.sheetAt = 96,
    this.titleSize = 26,
    this.object,
    this.titleBelow = false,
    this.big,
    this.bigSize = 25,
    this.live = false,
    this.small,
    this.child,
    this.keys = false,
    this.wide,
    this.overlap = 0,
    this.light = FieldLight.end,
    this.scene = HeadScene.islamia,
  });

  /// The place in Peshawar behind a green field. The others stay plain.
  final HeadScene scene;

  final FieldTone tone;

  /// Where the sheet starts, from the status bar. It starts lower when the
  /// text needs more room.
  final double sheetAt;

  /// Of the letters of the title in the first row. A long one is smaller.
  final double titleSize;
  final HeadObject? object;

  /// Whether the title of the page stands here in large letters. Its row then
  /// begins with the language.
  final bool titleBelow;

  /// The news of the page in large letters.
  final String? big;
  final double bigSize;

  /// Whether a screen reader says [big] when it changes.
  final bool live;
  final String? small;

  /// Under them, such as a button.
  final Widget? child;

  /// Whether the [child] are buttons and there is nothing above them. They
  /// bring the room to tap around them.
  final bool keys;

  /// Below all this: as wide as the page, it lies on the edge of the sheet and
  /// covers it by [overlap].
  final Widget? wide;
  final double overlap;

  final FieldLight light;
}

/// Where the light of the green field is: behind the thing at its end, in its
/// middle, or behind what lies on the edge of the sheet.
enum FieldLight { end, middle, below }

/// The margin at both sides of a page. The parts of a wide page stand in a
/// column in the middle.
double pageMargin(BuildContext context) {
  final media = MediaQuery.of(context);
  return math.max(
    20 + math.max(media.padding.left, media.padding.right),
    (media.size.width - 520) / 2 + 20,
  );
}

/// The top of a page: the coloured field with the title and what is new, the
/// round corners of the sheet and the object that stands there. It is the first
/// thing in the list of the page and scrolls with it.
class PageField extends StatelessWidget {
  const PageField({
    super.key,
    required this.title,
    this.head = const PageHead(),
    required this.gap,
    this.wordmark = false,
    this.leading,
    this.start,
    this.chip,
    this.action,
    this.profile,
  });

  final String title;
  final PageHead head;

  /// From the edge of the sheet to its first part.
  final double gap;

  /// Shows "HaqSathi" in place of the [title].
  final bool wordmark;

  /// The arrow back, in 48 dp.
  final Widget? leading;

  /// In place of the [title], where that stands below.
  final Widget? start;

  /// A label, or a few things to choose from.
  final Widget? chip;

  /// A button that is only an icon, in 48 dp.
  final Widget? action;

  /// The round buttons, in 48 dp each.
  final Widget? profile;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final scale = media.textScaler.scale(16) / 16;
    final side = pageMargin(context);
    final content = width - 2 * side;
    final ink = head.tone.ink(p);
    final small = theme.textTheme.bodySmall!;
    final urdu = Localizations.localeOf(context).languageCode == 'ur';

    // Large letters and small phones leave less room for the object. The text
    // keeps at least 55 % of the width.
    final object = scale >= 1.6 ? null : head.object;
    var shrink = 1.0;
    var room = content;
    if (object != null) {
      shrink = math.min(1, width / 390) * (1 - math.max(0, scale - 1) * .8);
      if (!object.centered) {
        if (scale > 1.05 || width < 360) {
          shrink = math.min(
            shrink,
            (content * .45 + 20 + 4 - object.end) / object.size,
          );
        }
        room = math.min(
          content,
          content + 20 + 4 - object.end - (object.size - object.air) * shrink,
        );
      }
    }

    final row = FieldRow(
      title: title,
      tone: head.tone,
      titleSize: head.titleSize,
      wordmark: wordmark,
      leading: leading,
      start: head.titleBelow ? start ?? const SizedBox.shrink() : null,
      chip: chip,
      action: action,
      profile: profile,
    );

    // The object stands on the edge of the sheet. All of it gets smaller from
    // there.
    Widget? standing;
    if (object != null) {
      final under = object.top + object.size - head.sheetAt;
      standing = PositionedDirectional(
        start: object.centered ? 0 : null,
        end: object.centered ? 0 : side - 20 + object.end,
        bottom: gap - under * shrink,
        child: IgnorePointer(
          child: Center(
            widthFactor: object.centered ? null : 1,
            heightFactor: 1,
            child: HaqPicture(object.picture, size: object.size * shrink),
          ),
        ),
      );
    }

    final lines = <Widget>[
      if (head.titleBelow)
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 5),
          child: Semantics(
            container: true,
            header: true,
            namesRoute: true,
            child: Text(
              title,
              style: theme.textTheme.headlineSmall!
                  .copyWith(color: ink, height: urdu ? null : 36 / 32)
                  .apply(fontSizeDelta: 6),
            ),
          ),
        ),
      if (head.big case final big?)
        Semantics(
          liveRegion: head.live,
          child: Text(
            big,
            style: _whole(
              context,
              big,
              theme.textTheme.titleLarge!
                  .copyWith(color: ink)
                  .apply(fontSizeDelta: head.bigSize - 25),
              room,
            ),
          ),
        ),
      if (head.small case final words?)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            words,
            style: small.copyWith(
              fontSize: small.fontSize! + (head.titleBelow ? 2.5 : .5),
              color: ink.withValues(alpha: .92),
              fontWeight: head.titleBelow ? FontWeight.w500 : null,
            ),
          ),
        ),
      if (head.child case final child?)
        Padding(
          padding: EdgeInsets.only(
            top: head.keys
                ? 0
                : head.big == null && head.small == null
                ? 2
                : 10,
          ),
          child: child,
        ),
    ];

    final welcome = head.scene == HeadScene.welcome;
    final atRest = object == null && head.wide == null && !welcome
        ? 96.0
        : head.sheetAt;
    final above = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: media.padding.top),
        row,
        if (lines.isNotEmpty)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              side,
              head.keys ? 7 : 10,
              side + content - room,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: lines,
            ),
          ),
        // Nothing stands behind an object in the middle.
        if (object != null && object.centered)
          SizedBox(height: (head.sheetAt - 78) * shrink),
        SizedBox(height: head.keys ? 11 : 16),
      ],
    );
    final below = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?head.wide,
        SizedBox(height: head.wide == null ? gap : gap - head.overlap),
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _signs(context),
      child: OnField(
        tone: head.tone,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: ink),
          child: IconTheme.merge(
            data: IconThemeData(color: ink),
            child: CustomPaint(
              painter: _FieldPainter(
                look: _FieldLook.of(head, p),
                under: gap,
                direction: Directionality.of(context),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: media.padding.top + atRest + gap,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  // What lies on the edge of the sheet does so too when there
                  // is not much above it.
                  fit: StackFit.passthrough,
                  children: [
                    if (head.tone == FieldTone.green)
                      Positioned.fill(
                        // Behind the round corners of the sheet too.
                        bottom: gap - 30,
                        child: PeshawarScene(head.scene),
                      ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: SheetPainter(
                          p.sheet,
                          under: gap,
                          stitched: head.tone == FieldTone.green,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [above, below],
                    ),
                    ?standing,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// [style], or smaller letters where a word or an amount is wider than [room]
  /// and would break.
  TextStyle _whole(
    BuildContext context,
    String text,
    TextStyle style,
    double room,
  ) {
    final word = textSize(context, text, style).word;
    return word <= room ? style : style.apply(fontSizeFactor: room / word);
  }

  SystemUiOverlayStyle _signs(BuildContext context) =>
      signsOn(context, head.tone);
}

/// The first row of a page: its title at the start, and at the end what belongs
/// there. See [PageField].
class FieldRow extends StatelessWidget {
  const FieldRow({
    super.key,
    required this.title,
    required this.tone,
    this.titleSize = 26,
    this.wordmark = false,
    this.leading,
    this.start,
    this.chip,
    this.action,
    this.profile,
  });

  final String title;
  final FieldTone tone;
  final double titleSize;
  final bool wordmark;
  final Widget? leading;

  /// In place of the title.
  final Widget? start;
  final Widget? chip;
  final Widget? action;
  final Widget? profile;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = pageMargin(context);
    // Beside the title there is no room for a label with large letters, nor
    // with two kinds of buttons.
    final inline =
        MediaQuery.textScalerOf(context).scale(16) <= 20 &&
        width >= (action == null || profile == null ? 340 : 440);
    // The buttons stay where they are, however high the title is.
    Widget beside(Widget child, AlignmentGeometry at, {double? wide}) =>
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: at,
            widthFactor: wide,
            heightFactor: 1,
            child: child,
          ),
        );
    final row = Padding(
      padding: EdgeInsetsDirectional.only(
        // The way to My Profile is higher than the title.
        top: profile == null ? 12 : 14,
        bottom: profile == null ? 2 : 0,
        start: leading == null ? side : side - 12,
        end: profile != null
            ? side - 2
            : action != null
            ? side - 12
            : side,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leading case final leading?) ...[
              leading,
              const SizedBox(width: 2),
            ],
            Expanded(
              child: switch (start) {
                final start? => beside(
                  FittedBox(fit: BoxFit.scaleDown, child: start),
                  AlignmentDirectional.centerStart,
                ),
                null => Semantics(
                  container: true,
                  header: true,
                  namesRoute: true,
                  child: wordmark
                      ? beside(
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: EntryBrandWordmark(light: tone.isDark),
                          ),
                          AlignmentDirectional.centerStart,
                        )
                      : _Title(
                          title,
                          size: titleSize,
                          color: tone.ink(HaqPalette.of(context)),
                        ),
                ),
              },
            ),
            if (inline)
              if (chip case final chip?) ...[
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: profile == null
                        ? width * .55
                        : (width - 2 * side) * (wordmark ? .55 : .42),
                  ),
                  child: beside(chip, Alignment.center, wide: 1),
                ),
              ],
            ?action,
            ?profile,
          ],
        ),
      ),
    );
    // Also a column without a label below: an open menu loses its button when
    // the row moves in the tree, as the phone is turned.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        if (chip case final chip? when !inline)
          Padding(
            padding: EdgeInsets.fromLTRB(side, 6, side, 0),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: chip,
            ),
          ),
      ],
    );
  }
}

/// The clock and the signs of the phone on a field of [tone].
SystemUiOverlayStyle signsOn(BuildContext context, FieldTone tone) {
  final light = tone.isDark || Theme.of(context).brightness == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    // Android names the icons, iOS what is behind them.
    statusBarIconBrightness: light ? Brightness.light : Brightness.dark,
    statusBarBrightness: light ? Brightness.dark : Brightness.light,
  );
}

/// Behind the clock the field stays when the page scrolls.
class FieldStrip extends StatelessWidget {
  const FieldStrip({super.key, required this.head});
  final PageHead head;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final top = MediaQuery.paddingOf(context).top;
    if (head.scene == HeadScene.welcome) {
      return IgnorePointer(
        child: ColoredBox(
          color: welcomeTop,
          child: SizedBox(height: top),
        ),
      );
    }
    return IgnorePointer(
      child: SizedBox(
        height: top,
        child: ClipRect(
          child: CustomPaint(
            painter: _FieldPainter(
              look: _FieldLook.of(head, p),
              height: top + head.sheetAt + 44,
              direction: Directionality.of(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// The colours of a field and where its light is.
class _FieldLook {
  const _FieldLook(
    this.colors, [
    this.reach = const Size(.64, .74),
    this.center = const Offset(.74, .62),
    this.middle = .44,
  ]);

  factory _FieldLook.of(PageHead head, HaqPalette p) => switch (head.tone) {
    FieldTone.green => switch (head.light) {
      FieldLight.end => _FieldLook([p.field1, p.field2, p.field3]),
      FieldLight.middle => _FieldLook(
        [p.field1, p.field2, p.field3],
        const Size(.58, .6),
        const Offset(.5, .52),
        .42,
      ),
      FieldLight.below => _FieldLook(
        [p.field1, p.field2, p.field3],
        const Size(.74, .56),
        const Offset(.5, .8),
        .48,
      ),
    },
    FieldTone.red => _FieldLook(
      [p.alarm1, p.alarm2, p.alarm3],
      const Size(.46, .58),
      const Offset(.72, .56),
      .46,
    ),
    FieldTone.mint => _FieldLook([p.mint]),
    FieldTone.pill => _FieldLook([p.pill]),
  };

  final List<Color> colors;

  /// How far the light reaches and where it is, as parts of the field.
  final Size reach;
  final Offset center;
  final double middle;

  Paint paint(Rect field, TextDirection direction) {
    if (colors.length == 1) return Paint()..color = colors.first;
    final x = direction == TextDirection.ltr ? center.dx : 1 - center.dx;
    final rx = field.width * reach.width;
    final ry = field.height * reach.height;
    final to = Matrix4.identity()
      ..translateByDouble(field.width * x, field.height * center.dy, 0, 1)
      ..scaleByDouble(rx, ry, 1, 1);
    return Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        1,
        colors,
        [0, middle, 1],
        TileMode.clamp,
        to.storage,
      );
  }

  @override
  bool operator ==(Object other) =>
      other is _FieldLook &&
      other.colors.length == colors.length &&
      other.colors.first == colors.first &&
      other.colors.last == colors.last &&
      other.center == center;

  @override
  int get hashCode => Object.hash(colors.first, colors.last, center);
}

class _FieldPainter extends CustomPainter {
  const _FieldPainter({
    required this.look,
    required this.direction,
    this.under = 0,
    this.height,
  });

  final _FieldLook look;

  final TextDirection direction;

  /// How far the sheet reaches into this box from below.
  final double under;

  /// Of the field, when it is higher than what is shown of it.
  final double? height;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = size.height - under;
    final field = Rect.fromLTWH(0, 0, size.width, height ?? edge + 44);
    canvas.drawRect(field, look.paint(field, direction));
  }

  @override
  bool shouldRepaint(_FieldPainter old) =>
      old.look != look ||
      old.under != under ||
      old.height != height ||
      old.direction != direction;
}

/// The title of a page. It gets smaller to stay on one line, down to 20, and
/// has more lines only after that.
/// The title of a page. The middle of its first line is the middle of the
/// buttons beside it.
class _Title extends StatelessWidget {
  const _Title(this.title, {required this.size, required this.color});
  final String title;

  /// In English. The letters of Urdu titles are a little smaller.
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineSmall!;
    final largest = style.fontSize! + size - 26;
    TextStyle sized(double size) => style.copyWith(
      color: color,
      fontSize: size,
      letterSpacing: style.letterSpacing! * size / style.fontSize!,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final measure = TextPainter(
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
        );
        double widthOf(String words, double size) {
          measure
            ..text = TextSpan(text: words, style: sized(size))
            ..layout();
          return measure.width;
        }

        var size = largest;
        while (size > 17 && widthOf(title, size) > box.maxWidth) {
          size -= .5;
        }
        // No word is broken in two.
        final words = title.split(RegExp(r'\s+'));
        while (size > 14 &&
            words.any((word) => widthOf(word, size) > box.maxWidth)) {
          size -= .5;
        }
        widthOf(title, size);
        final above = (48 - measure.preferredLineHeight) / 2;
        measure.dispose();
        return Transform.translate(
          offset: Offset(0, math.min(0, above)),
          child: Padding(
            padding: EdgeInsets.only(top: math.max(0, above)),
            child: Text(title, style: sized(size)),
          ),
        );
      },
    );
  }
}

/// "HaqSathi" in place of a title.
class EntryBrandWordmark extends StatelessWidget {
  const EntryBrandWordmark({super.key, this.light = false, this.size = 23});

  /// On green or red.
  final bool light;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: size,
          height: 30 / 23,
          letterSpacing: -size * .025,
          fontWeight: FontWeight.w800,
          color: light ? Colors.white : p.ink,
        ),
        children: [
          const TextSpan(text: 'Haq'),
          TextSpan(
            text: 'Sathi',
            style: TextStyle(color: light ? const Color(0xFFF0CF86) : p.green),
          ),
        ],
      ),
    );
  }
}

/// EN / اردو in the field of the pages that come before the settings. The pill
/// is 38 dp high; each half can be tapped in 48 dp.
class EntryLanguagePill extends StatelessWidget {
  const EntryLanguagePill({
    super.key,
    required this.urdu,
    required this.onSelect,
  });

  final bool urdu;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final light = (OnField.of(context) ?? FieldTone.mint).isDark;
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          top: 5,
          bottom: 5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: light ? const Color(0x24FFFFFF) : p.sheet,
              border: Border.all(
                color: light ? const Color(0x47FFFFFF) : p.keyLine,
              ),
              borderRadius: BorderRadius.circular(19),
            ),
          ),
        ),
        Row(
          // EN stands before اردو in both languages.
          textDirection: TextDirection.ltr,
          mainAxisSize: MainAxisSize.min,
          children: [
            _LanguageHalf(
              label: 'EN',
              selected: !urdu,
              light: light,
              onTap: urdu ? () => onSelect('en') : null,
            ),
            _LanguageHalf(
              label: 'اردو',
              selected: urdu,
              light: light,
              onTap: urdu ? null : () => onSelect('ur'),
            ),
          ],
        ),
      ],
    );
  }
}

class _LanguageHalf extends StatelessWidget {
  const _LanguageHalf({
    required this.label,
    required this.selected,
    required this.light,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool light;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final (fill, ink) = !selected
        ? (Colors.transparent, light ? Colors.white : p.mute)
        : light
        ? (Colors.white, HaqPalette.accent)
        : (HaqPalette.accent, Colors.white);
    final urdu = label != 'EN';
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 50, minHeight: 48),
            child: Padding(
              padding: EdgeInsets.fromLTRB(urdu ? 0 : 3, 8, urdu ? 3 : 0, 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: ExcludeSemantics(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontFamily: urdu ? AppTheme.urduFont : 'Inter',
                          fontSize: 14,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          height: urdu ? 1.6 : 1.3,
                          color: ink,
                        ),
                      ),
                    ),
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

/// The scales of the app, for the moment before its first page.
class HaqLogo extends StatelessWidget {
  const HaqLogo({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => HaqPicture('scales', size: size);
}
