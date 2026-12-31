import 'package:material_ui/material_ui.dart';

import 'haq_key.dart';

/// The border of a field to type in: a thin line, and the shadow of an edge
/// that the field is pressed in by.
class WellBorder extends OutlineInputBorder {
  const WellBorder({
    required super.borderSide,
    required this.shade,
    super.borderRadius = const BorderRadius.all(Radius.circular(15)),
  }) : super(gapPadding: 0);

  /// The colour of the shadow.
  final Color shade;

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    final box = borderRadius.resolve(textDirection).toRRect(rect);
    canvas
      ..save()
      ..clipRRect(box);
    paintSunk(canvas, box, shade, from: 2, soft: 4);
    canvas.restore();
    if (borderSide.style == BorderStyle.none) return;
    // The line lies inside the box.
    canvas.drawRRect(
      box.deflate(borderSide.width / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderSide.width
        ..color = borderSide.color,
    );
  }

  @override
  WellBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => WellBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
    shade: shade,
  );

  @override
  WellBorder scale(double t) => WellBorder(
    borderSide: borderSide.scale(t),
    borderRadius: borderRadius * t,
    shade: shade,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is WellBorder
      ? copyWith(
          borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
          borderRadius: BorderRadius.lerp(a.borderRadius, borderRadius, t),
        )
      : super.lerpFrom(a, t);

  @override
  bool operator ==(Object other) =>
      other is WellBorder &&
      other.borderSide == borderSide &&
      other.borderRadius == borderRadius &&
      other.shade == shade;

  @override
  int get hashCode => Object.hash(borderSide, borderRadius, shade);
}
