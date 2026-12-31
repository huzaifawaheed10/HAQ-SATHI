import 'package:material_ui/material_ui.dart';

import 'haq_key.dart';
import 'haq_palette.dart';

/// Metal and glaze of the design, painted without pictures. They are the same
/// in light and dark mode.
abstract final class HaqBrass {
  /// The ball of a switch that is on, and of a slider.
  static const ball = RadialGradient(
    center: _light,
    radius: _reach,
    colors: [Color(0xFFFFF4D2), Color(0xFFE4B65C), Color(0xFFA5761F)],
    stops: [0, .45, 1],
  );

  /// The ball of a switch that is off.
  static const whiteBall = RadialGradient(
    center: _light,
    radius: _reach,
    colors: [Colors.white, Color(0xFFEBF0ED), Color(0xFFC3CFC8)],
    stops: [0, .5, 1],
  );

  /// The coin of a note and of a numbered step.
  static const coin = RadialGradient(
    center: _light,
    radius: _reach,
    colors: [Color(0xFFFFF1C9), Color(0xFFE0B155), Color(0xFFA5761F)],
    stops: [0, .48, 1],
  );

  /// The point of a list.
  static const point = RadialGradient(
    center: Alignment(-.3, -.4),
    radius: .955,
    colors: [Color(0xFFF3D48D), Color(0xFFA5761F)],
  );

  /// The full part of a bar and of a slider.
  static const greenBar = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF3F9C7B), Color(0xFF17604A), Color(0xFF0F4333)],
    stops: [0, .55, 1],
  );

  /// The light comes from the upper left, in Urdu too.
  static const _light = Alignment(-.3, -.44);
  static const _reach = .97;
}

/// A pressed-in track, full up to [value]. It starts at the right in Urdu.
void paintBar(
  Canvas canvas,
  Rect box,
  double value, {
  required HaqPalette palette,
  required TextDirection direction,
}) {
  final round = Radius.circular(box.height / 2);
  final track = RRect.fromRectAndRadius(box, round);
  canvas
    ..drawRRect(track, Paint()..color = palette.track)
    ..save()
    ..clipRRect(track);
  paintSunk(
    canvas,
    track,
    palette.shade.withValues(alpha: .25),
    from: 2,
    soft: 3,
  );
  canvas.restore();
  final width = box.width * value.clamp(0, 1);
  if (width <= 0) return;
  final full = direction == TextDirection.ltr
      ? Rect.fromLTWH(box.left, box.top, width, box.height)
      : Rect.fromLTWH(box.right - width, box.top, width, box.height);
  canvas
    ..drawRRect(
      RRect.fromRectAndRadius(full.shift(const Offset(0, 1)), round),
      Paint()..color = palette.shade.withValues(alpha: .25),
    )
    ..drawRRect(
      RRect.fromRectAndRadius(full, round),
      Paint()..shader = HaqBrass.greenBar.createShader(full),
    );
}

/// The track of a slider. It reaches to both ends of the slider, under the
/// ball at its first and last place.
class BrassTrack extends SliderTrackShape with BaseSliderTrackShape {
  const BrassTrack(this.palette);
  final HaqPalette palette;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final box = Rect.fromLTRB(
      rect.left - BrassThumb.radius,
      rect.top,
      rect.right + BrassThumb.radius,
      rect.bottom,
    );
    final full = textDirection == TextDirection.ltr
        ? thumbCenter.dx - box.left
        : box.right - thumbCenter.dx;
    paintBar(
      context.canvas,
      box,
      full / box.width,
      palette: palette,
      direction: textDirection,
    );
  }
}

/// The ball of a slider.
class BrassThumb extends SliderComponentShape {
  const BrassThumb();
  static const double radius = 17;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) => paintBall(context.canvas, center, radius, HaqBrass.ball);
}

/// A ball with its shadow.
void paintBall(Canvas canvas, Offset center, double radius, Gradient look) =>
    canvas
      ..drawCircle(
        center.translate(0, 2.5),
        radius,
        Paint()
          ..color = const Color(0x66131F1B)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      )
      ..drawCircle(
        center,
        radius,
        Paint()
          ..shader = look.createShader(
            Rect.fromCircle(center: center, radius: radius),
          ),
      );

/// The pressed-in pad under the chosen tab at the bottom, 58 by 32.
class TabPad extends ShapeBorder {
  const TabPad({required this.shade});

  /// Of the shadow in it.
  final Color shade;

  RRect _pad(Rect rect) => RRect.fromRectAndRadius(
    Rect.fromCenter(center: rect.center, width: 58, height: 32),
    const Radius.circular(12),
  );

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_pad(rect));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas
      ..save()
      ..clipRRect(_pad(rect));
    paintSunk(canvas, _pad(rect), shade, from: 2, soft: 4);
    canvas.restore();
  }

  @override
  TabPad scale(double t) => this;
}
