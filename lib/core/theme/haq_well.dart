import 'package:material_ui/material_ui.dart';

import 'haq_key.dart';

/// The border of a field to type in: a thin line, and the shadow of an edge
/// that the field is pressed in by.
class WellBorder extends OutlineInputBorder {
  const WellBorder({
    required super.borderSide,
    required this.shade,
    super.borderRadius = const BorderRadius.all(Radius.circular(15)),
    // Material moves the text of every field by this, not only a label that
    // stands on the line.
    super.gapPadding = 0,
  });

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
    // The line lies inside the box, with a gap for a label that stands on it.
    super.paint(
      canvas,
      rect,
      gapStart: gapStart,
      gapExtent: gapExtent,
      gapPercentage: gapPercentage,
      textDirection: textDirection,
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
    gapPadding: gapPadding ?? this.gapPadding,
  );

  @override
  WellBorder scale(double t) => WellBorder(
    borderSide: borderSide.scale(t),
    borderRadius: borderRadius * t,
    shade: shade,
    gapPadding: gapPadding * t,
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
      other.gapPadding == gapPadding &&
      other.shade == shade;

  @override
  int get hashCode => Object.hash(borderSide, borderRadius, gapPadding, shade);
}
