import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/text/text_size.dart';
import '../../core/theme/haq_brass.dart';
import '../../core/theme/haq_icons.dart';
import '../../core/theme/urdu_letters.dart';
import 'beside_or_below.dart';
import 'entry_header.dart';
import 'haq_controls.dart';

export 'beside_or_below.dart';
export 'haq_controls.dart';
export 'haq_dropdown.dart';
export 'haq_picture.dart';
export 'haq_plate.dart';

/// The colours of a [HaqChip].
enum HaqTone { mint, gold, red, plain }

/// A flat label, such as "Verified". In the coloured field at the top of a
/// page it is a little higher and takes the colour of the field.
class HaqChip extends StatelessWidget {
  const HaqChip(this.label, {super.key, this.tone = HaqTone.mint});

  final String label;
  final HaqTone tone;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final field = tone == HaqTone.red ? null : OnField.of(context);
    final (fill, ink) = switch (field) {
      null => switch (tone) {
        HaqTone.mint => (p.pill, p.green),
        HaqTone.gold => (p.goldBack, p.goldInk),
        HaqTone.red => (p.redBack, p.redInk),
        HaqTone.plain => (p.track, p.mute),
      },
      final field when field.isDark => (const Color(0x2BFFFFFF), Colors.white),
      // White on mint, by day and by night.
      _ => (Colors.white, const Color(0xFF134E3A)),
    };
    final style = Theme.of(context).textTheme.labelSmall!;
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    final high = urdu ? urduRoom(context, style, .3) : 5.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: field == null ? 10 : 12,
        vertical: field == null ? high : high + 2,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(field == null ? 9 : 11),
      ),
      child: Text(
        label,
        style: style.copyWith(
          color: ink,
          fontSize: field == null ? null : style.fontSize! + .5,
          height: field == null ? null : style.height! * .964,
        ),
      ),
    );
  }
}

/// A part of a page, with its title. It stands on the paper without a box.
class HaqSection extends StatelessWidget {
  const HaqSection({
    super.key,
    this.title,
    this.end,
    this.menu,
    this.gap = 10,
    required this.child,
  });
  final String? title;

  /// At the end of the row of the [title].
  final Widget? end;

  /// After [end].
  final HaqMenu? menu;

  /// From the [title] to the [child].
  final double gap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (title == null && end == null) return child;
    final style = Theme.of(context).textTheme.titleMedium!;
    final part = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(end: menu == null ? 0 : 34),
          child: switch (end) {
            final end? => BesideOrBelow(
              start: Text(title ?? '', style: style),
              end: end,
            ),
            null => Text(title ?? '', style: style),
          },
        ),
        SizedBox(height: gap),
        child,
      ],
    );
    if (menu == null) return part;
    // The three dots stand beside the first line. The area to tap them in is
    // larger, but takes no room from the text.
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return Stack(
      children: [
        part,
        PositionedDirectional(
          top: math.max(0, (line - 24) / 2),
          end: 0,
          child: menu!,
        ),
      ],
    );
  }
}

/// A thin line between two parts of a page.
class HaqLine extends StatelessWidget {
  const HaqLine({super.key});

  @override
  Widget build(BuildContext context) => const Divider();
}

/// [parts] with a [HaqLine] between each two of them.
List<Widget> withLines(List<Widget> parts) => [
  for (final (index, part) in parts.indexed) ...[
    if (index > 0) const HaqLine(),
    part,
  ],
];

/// A small brass coin with the "i" of a note, or the number of a step.
class HaqCoin extends StatelessWidget {
  const HaqCoin({super.key, this.number}) : _check = false;

  /// With a tick, for what is true.
  const HaqCoin.check({super.key}) : number = null, _check = true;

  final int? number;
  final bool _check;

  @override
  Widget build(BuildContext context) {
    final size = _check
        ? 32.0
        : number == null
        ? 24.0
        : 28.0;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _CoinPainter(info: number == null && !_check),
        child: switch (number) {
          final number? => SizedBox.square(
            dimension: size,
            child: Center(
              child: Text(
                '$number',
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 15,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: HaqPalette.onBrass,
                ),
              ),
            ),
          ),
          null when _check => const SizedBox.square(
            dimension: 32,
            child: Icon(HaqIcons.tick, size: 18, color: HaqPalette.onBrass),
          ),
          null => null,
        },
      ),
    );
  }
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter({required this.info});
  final bool info;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    paintBall(canvas, center, size.width / 2, HaqBrass.coin);
    if (!info) return;
    // The letter i with its feet: no font of the app has one.
    final ink = Paint()..color = HaqPalette.onBrass;
    canvas
      ..drawCircle(center.translate(-.1, -4.9), 1.45, ink)
      ..drawRect(
        Rect.fromLTRB(
          center.dx - 1.2,
          center.dy - 2,
          center.dx + 1.2,
          center.dy + 5,
        ),
        ink,
      )
      ..drawRect(
        Rect.fromLTRB(
          center.dx - 2.7,
          center.dy - 2,
          center.dx + 1.2,
          center.dy - .9,
        ),
        ink,
      )
      ..drawRect(
        Rect.fromLTRB(
          center.dx - 2.9,
          center.dy + 3.9,
          center.dx + 2.9,
          center.dy + 5,
        ),
        ink,
      );
  }

  @override
  bool shouldRepaint(_CoinPainter old) => old.info != info;
}

/// Something small in front of a text, in the middle of its first line.
class _Marked extends StatelessWidget {
  const _Marked({required this.mark, required this.style, required this.child});
  final Widget mark;
  final TextStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ConstrainedBox(
        constraints: BoxConstraints(
          minHeight:
              MediaQuery.textScalerOf(context).scale(style.fontSize!) *
              style.height!,
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: mark),
      ),
      const SizedBox(width: 11),
      Expanded(child: child),
    ],
  );
}

/// A short remark: a brass coin and green words.
class HaqNote extends StatelessWidget {
  const HaqNote(String this.text, {super.key}) : child = null;

  /// A remark with a link in it. Its text takes the [style].
  const HaqNote.of(Widget this.child, {super.key}) : text = null;

  final String? text;
  final Widget? child;

  static TextStyle style(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall!
          .copyWith(color: HaqPalette.of(context).green);

  @override
  Widget build(BuildContext context) => _Marked(
    mark: const HaqCoin(),
    style: style(context),
    child: child ?? Text(text!, style: style(context)),
  );
}

/// A list with brass points in front. *Words* between stars are bold.
class HaqBullets extends StatelessWidget {
  const HaqBullets(this.items, {super.key, this.quiet = false});
  final List<String> items;

  /// Small and grey, for what was done before.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final style = quiet
        ? texts.bodySmall!.copyWith(color: HaqPalette.of(context).mute)
        : texts.bodyMedium!;
    return Column(
      children: [
        for (final (index, item) in items.indexed) ...[
          if (index > 0) SizedBox(height: quiet ? 6 : 9),
          _Marked(
            mark: const HaqPoint(),
            style: style,
            child: Text.rich(
              TextSpan(
                children: [
                  for (final (part, words) in item.split('*').indexed)
                    TextSpan(
                      text: words,
                      style: part.isOdd
                          ? const TextStyle(fontWeight: FontWeight.w700)
                          : null,
                    ),
                ],
              ),
              style: style,
            ),
          ),
        ],
      ],
    );
  }
}

/// Steps one after the other, with their numbers on brass coins.
class HaqSteps extends StatelessWidget {
  const HaqSteps(this.steps, {super.key});
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!;
    return Column(
      spacing: 9,
      children: [
        for (final (index, step) in steps.indexed)
          _Marked(
            mark: HaqCoin(number: index + 1),
            style: style,
            child: Padding(
              // The coin is a little higher than a line.
              padding: const EdgeInsets.only(top: 2),
              child: Text(step, style: style),
            ),
          ),
      ],
    );
  }
}

/// One line of a list with a brass point in front, for a text that is made
/// elsewhere.
class HaqBullet extends StatelessWidget {
  const HaqBullet(this.child, {super.key, required this.style});
  final Widget child;

  /// Of the first line of the [child].
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      _Marked(mark: const HaqPoint(), style: style, child: child);
}

/// The place of a lawyer in a list that is loading: a plate without a name and
/// two grey lines.
class HaqBlankRow extends StatelessWidget {
  const HaqBlankRow({super.key});

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    Widget line(double part, double height, Color color) =>
        FractionallySizedBox(
          widthFactor: part,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height / 2),
            ),
          ),
        );
    return ExcludeSemantics(
      child: Row(
        spacing: 14,
        children: [
          Container(
            width: 104,
            height: 66,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: p.bone3, width: 4),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [p.bone1, p.bone2],
              ),
              boxShadow: [
                BoxShadow(
                  color: p.shade.withValues(alpha: .12),
                  offset: const Offset(0, 3),
                  blurRadius: 5,
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [line(.88, 13, p.bone1), line(.58, 11, p.bone3)],
            ),
          ),
        ],
      ),
    );
  }
}

/// The brass point of a list.
class HaqPoint extends StatelessWidget {
  const HaqPoint({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 8,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: HaqBrass.point,
      ),
    ),
  );
}

/// A number over what it counts, for [HaqNumbers].
class HaqMetric extends StatelessWidget {
  const HaqMetric({
    super.key,
    required this.value,
    required this.label,
    this.color,
  }) : _size = 1;

  /// In a row of others: one size for all of them.
  HaqMetric._of(HaqMetric one, this._size)
    : value = one.value,
      label = one.label,
      color = one.color,
      super(key: one.key);

  final String value;
  final String label;
  final Color? color;
  final double _size;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                // One line, also where Flutter measures an Urdu one twice.
                softWrap: false,
                textAlign: TextAlign.left,
                style: valueStyle(context)
                    .copyWith(color: color)
                    .apply(fontSizeFactor: _size),
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: labelStyle(context),
            ),
          ],
        ),
      ),
    );
  }

  static TextStyle valueStyle(BuildContext context) =>
      Theme.of(context).textTheme.titleLarge!.copyWith(
        fontSize: 21,
        height: 27 / 21,
        letterSpacing: -.42,
        color: HaqPalette.of(context).ink,
      );

  static TextStyle labelStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .labelSmall!
      .copyWith(
        color: HaqPalette.of(context).mute,
        fontWeight: FontWeight.w400,
      );
}

/// Numbers side by side with thin lines between them. With large letters, or a
/// long word, they stand under each other.
class HaqNumbers extends StatelessWidget {
  const HaqNumbers(this.numbers, {super.key});
  final List<HaqMetric> numbers;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final label = HaqMetric.labelStyle(context);
      final value = HaqMetric.valueStyle(context);
      final labels = [
        for (final one in numbers) textSize(context, one.label, label),
      ];
      final free = box.maxWidth - (numbers.length - 1);
      final equal = free / numbers.length - 2;
      if (MediaQuery.textScalerOf(context).scale(16) > 21 ||
          labels.any((one) => one.word > equal)) {
        return HaqRows([
          for (final number in numbers)
            HaqFact(
              number.label,
              number.value,
              number: TextStyle(color: number.color),
            ),
        ]);
      }
      // Where that keeps a label on one line, its column is a little wider
      // than the others.
      final values = [
        for (final one in numbers) textSize(context, one.value, value).line,
      ];
      final needs = [
        for (final (index, one) in labels.indexed)
          math.max(one.line, values[index]),
      ];
      final spare =
          (free - needs.reduce((sum, one) => sum + one)) / numbers.length;
      final uneven = spare >= 4 && labels.any((one) => one.line > equal);
      final columns = [
        for (final need in needs) uneven ? need + spare : free / numbers.length,
      ];
      // A long amount does not touch the lines beside it.
      final size = [
        for (final (index, one) in values.indexed) (columns[index] - 8) / one,
      ].reduce(math.min).clamp(.7, 1.0);
      final line = HaqPalette.of(context).line;
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, number) in numbers.indexed) ...[
              if (index > 0) SizedBox(width: 1, child: ColoredBox(color: line)),
              SizedBox(
                width: columns[index],
                child: HaqMetric._of(number, size),
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// A name at the start of the row and what it is at the end.
class HaqFact extends StatelessWidget {
  const HaqFact(this.label, this.value, {super.key, this.color, this.number});
  final String label;
  final String value;

  /// Of the [label]. It is grey when there is none.
  final Color? color;

  /// The look of the [value]. It is dark and half bold when there is none.
  final TextStyle? number;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: LongPage.of(context) ? 33 : 42),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: BesideOrBelow(
            gap: 14,
            below: 0,
            shares: true,
            atEnd: true,
            start: Text(
              label,
              style: style.copyWith(
                color: color ?? HaqPalette.of(context).mute,
              ),
            ),
            end: Text(
              value,
              textAlign: TextAlign.end,
              style: style.copyWith(fontWeight: FontWeight.w600).merge(number),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rows with a thin line between each two of them.
class HaqRows extends StatelessWidget {
  const HaqRows(this.rows, {super.key, this.closed = false});
  final List<Widget> rows;

  /// Whether there is a line under the last one too.
  final bool closed;

  @override
  Widget build(BuildContext context) {
    final line = BorderSide(color: HaqPalette.of(context).line);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, row) in rows.indexed)
          if (index == rows.length - 1 && !closed)
            row
          else
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(border: Border(bottom: line)),
              child: row,
            ),
      ],
    );
  }
}

/// How much of something there is: its name, the number and a pressed-in bar.
class HaqBar extends StatelessWidget {
  const HaqBar({
    super.key,
    required this.label,
    required this.value,
    required this.part,
  });
  final String label;
  final String value;

  /// From 0 to 1.
  final double part;

  static const track = Key('track of a bar');

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final style = Theme.of(context).textTheme.bodyMedium!;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BesideOrBelow(
            below: 0,
            atEnd: true,
            start: Text(
              label,
              style: style.copyWith(fontWeight: FontWeight.w500),
            ),
            end: Text(
              value,
              style: style.copyWith(
                fontWeight: FontWeight.w600,
                color: p.green,
              ),
            ),
          ),
          const SizedBox(height: 6),
          CustomPaint(
            key: track,
            size: const Size(double.infinity, 13),
            painter: _BarPainter(p, part, Directionality.of(context)),
          ),
        ],
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.palette, this.part, this.direction);
  final HaqPalette palette;
  final double part;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) => paintBar(
    canvas,
    Offset.zero & size,
    part,
    palette: palette,
    direction: direction,
  );

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.palette != palette || old.part != part || old.direction != direction;
}

/// The number of an article, in a list or under a question.
String articleChip(String number, {required bool ur}) =>
    ur ? 'آرٹیکل $number' : 'Art. $number';

/// A sentence with links: the words in [square brackets], each with its own
/// entry in [onTap].
class LinkedText extends StatefulWidget {
  const LinkedText(
    this.text, {
    super.key,
    required this.onTap,
    this.textAlign,
    this.style,
  }) : before = '',
       textDirection = null;

  /// [before] as it is, whatever brackets it has, and one link after it.
  LinkedText.after(
    this.before, {
    super.key,
    required String link,
    required VoidCallback onTap,
    this.style,
    this.textDirection,
  }) : text = '[$link]',
       onTap = [onTap],
       textAlign = null;

  final String before;
  final String text;
  final List<VoidCallback?> onTap;
  final TextAlign? textAlign;
  final TextStyle? style;
  final TextDirection? textDirection;

  @override
  State<LinkedText> createState() => _LinkedTextState();
}

class _LinkedTextState extends State<LinkedText> {
  final _taps = <TapGestureRecognizer>[];

  void _release() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _release();
    final p = HaqPalette.of(context);
    final spans = [if (widget.before.isNotEmpty) TextSpan(text: widget.before)];
    for (final part in widget.text.split('[')) {
      final end = part.indexOf(']');
      if (end < 0) {
        spans.add(TextSpan(text: part));
        continue;
      }
      final tap = TapGestureRecognizer()..onTap = widget.onTap[_taps.length];
      _taps.add(tap);
      spans
        ..add(
          TextSpan(
            text: part.substring(0, end),
            style: TextStyle(
              color: p.green,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationColor: p.green,
            ),
            recognizer: tap,
          ),
        )
        ..add(TextSpan(text: part.substring(end + 1)));
    }
    return Text.rich(
      TextSpan(children: spans),
      textAlign: widget.textAlign,
      textDirection: widget.textDirection,
      style:
          widget.style ??
          Theme.of(context).textTheme.bodySmall!.copyWith(color: p.mute),
    );
  }
}

/// Around what a sheet holds that opens from below.
const sheetMargins = EdgeInsets.fromLTRB(20, 24, 20, 24);

/// Opens [children] from below, under [title].
Future<void> showHaqSheet(
  BuildContext context,
  String title,
  List<Widget> children,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => SafeArea(
    child: SingleChildScrollView(
      padding: sheetMargins,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 13,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          ...children,
        ],
      ),
    ),
  ),
);
