import 'package:material_ui/material_ui.dart';

/// Places in Peshawar, drawn by tool/peshawar_scenes.py.
enum HeadScene {
  /// Islamia College.
  islamia('scene_islamia'),

  /// Bab-e-Khyber.
  khyber('scene_khyber'),

  /// Islamia College under an arch, in full colours, for the first page.
  welcome('welcome');

  const HeadScene(this.picture);
  final String picture;
}

/// Behind the clock on the first page.
const welcomeTop = Color(0xFF0B2A20);

/// Fills the green field of a page. Only a decoration: a screen reader does not
/// hear it. Where the text stands it is darker.
class PeshawarScene extends StatelessWidget {
  const PeshawarScene(this.scene, {super.key});
  final HeadScene scene;

  @override
  Widget build(BuildContext context) {
    final full = scene == HeadScene.welcome;
    final clock = MediaQuery.paddingOf(context).top;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/${scene.picture}.webp',
              fit: full ? BoxFit.cover : BoxFit.fitWidth,
              alignment: Alignment.bottomCenter,
              opacity: full ? null : const AlwaysStoppedAnimation(.85),
              excludeFromSemantics: true,
              gaplessPlayback: true,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: full
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        // As dark as the strip behind the clock, down to it.
                        stops: [(clock / box.maxHeight).clamp(0, .3), .45],
                        colors: const [welcomeTop, Color(0x000B2A20)],
                      )
                    : const LinearGradient(
                        begin: AlignmentDirectional.centerStart,
                        end: AlignmentDirectional.centerEnd,
                        stops: [.35, 1],
                        colors: [Color(0xB80F4333), Color(0x000F4333)],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The upper edge of the sheet of paper with its round corners. Under a green
/// field it is embroidered in the colours of Swat.
class SheetPainter extends CustomPainter {
  const SheetPainter(this.sheet, {required this.under, required this.stitched});
  final Color sheet;

  /// How far the sheet reaches into the box from below.
  final double under;
  final bool stitched;

  static const _band = 9.0;
  static const _night = Color(0xFF0B2A20);
  static const _brass = Color(0xFFD9A441);
  static const _magenta = Color(0xFFD12C7F);
  static const _light = Color(0xFFFFF0CF);

  @override
  void paint(Canvas canvas, Size size) {
    final edge = size.height - under;
    RRect paper(double down) => RRect.fromLTRBAndCorners(
      0,
      edge + down,
      size.width,
      // The bands end above the lower edge of the sheet, which covers them.
      edge + (down < 0 ? 36 : 46),
      topLeft: const Radius.circular(30),
      topRight: const Radius.circular(30),
    );
    if (!stitched) {
      canvas.drawRRect(paper(0), Paint()..color = sheet);
      return;
    }
    canvas
      ..drawRRect(paper(-_band), Paint()..color = _brass)
      ..drawRRect(paper(1.2 - _band), Paint()..color = _night)
      ..save()
      ..clipRRect(paper(1.2 - _band));
    final middle = edge - _band / 2;
    void stone(double x, double reach, Color color) => canvas.drawPath(
      Path()
        ..moveTo(x, middle - reach)
        ..lineTo(x + reach, middle)
        ..lineTo(x, middle + reach)
        ..lineTo(x - reach, middle)
        ..close(),
      Paint()..color = color,
    );
    const step = 13.0;
    // From the middle, so that both ends are the same.
    for (var x = size.width / 2 % step; x < size.width; x += step) {
      if (x < 22 || x > size.width - 22) continue;
      stone(x, 3.4, _magenta);
      stone(x, 1.3, _light);
      stone(x + step / 2, 1.2, _brass);
    }
    canvas
      ..restore()
      ..drawRRect(paper(-1), Paint()..color = _brass)
      ..drawRRect(paper(0), Paint()..color = sheet);
  }

  @override
  bool shouldRepaint(SheetPainter old) =>
      old.sheet != sheet || old.under != under || old.stitched != stitched;
}
