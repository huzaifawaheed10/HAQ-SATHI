import 'package:material_ui/material_ui.dart';

import 'entry_header.dart';

/// The back of a law book with the number of its article in gold.
class HaqSpine extends StatelessWidget {
  const HaqSpine(this.number, {super.key, this.width = 42, this.height = 152})
    : cut = false,
      gone = false;

  /// The dark place of a book that was taken out of the shelf.
  const HaqSpine.gone(this.number, {super.key})
    : width = 42,
      height = 152,
      cut = false,
      gone = true;

  /// Only the middle of it, for a row of a list.
  const HaqSpine.short(this.number, {super.key})
    : width = 30,
      height = 46,
      cut = true,
      gone = false;

  final String number;
  final double width;
  final double height;
  final bool cut;
  final bool gone;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: ClipRect(
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (gone)
            const Positioned.fill(top: 6, child: CustomPaint(painter: _Gap()))
          else
            Positioned(
              left: 0,
              top: cut ? -39 : 0,
              width: width,
              height: cut ? 117 : height,
              child: Image.asset(
                'assets/images/spine.webp',
                fit: BoxFit.fill,
                cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
                excludeFromSemantics: true,
              ),
            ),
          Padding(
            padding: EdgeInsets.only(bottom: cut ? 2 : 12),
            child: Text(
              number,
              // The book does not grow with the letters.
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: cut ? 13 : 15,
                height: 1.3,
                fontWeight: FontWeight.w800,
                color: HaqPalette.goldLetters,
                shadows: const [
                  Shadow(
                    color: Color(0x8C000000),
                    offset: Offset(0, 1),
                    blurRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Dark between the two books beside it, and open at the top.
class _Gap extends CustomPainter {
  const _Gap();

  static const _dark = Color(0xFF04140E);

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas
      ..saveLayer(box, Paint())
      ..drawRect(
        box,
        Paint()
          ..shader = LinearGradient(
            colors: [
              _dark.withValues(alpha: .86),
              _dark.withValues(alpha: .6),
              _dark.withValues(alpha: .6),
              _dark.withValues(alpha: .82),
            ],
            stops: const [0, .4, .6, 1],
          ).createShader(box),
      )
      // It fades in from above.
      ..drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [Color(0x00000000), Color(0xFF000000)],
            stops: [0, 34 / size.height],
          ).createShader(box),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_Gap old) => false;
}
