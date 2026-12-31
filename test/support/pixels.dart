import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// What is drawn on the screen, dot by dot. The part to look at has a
/// [RepaintBoundary] around it, and one dot for each dp.
final class Pixels {
  Pixels._(this._bytes, this._width, this._origin);
  final ByteData _bytes;
  final int _width;
  final Offset _origin;

  static Future<Pixels> of(WidgetTester tester, Finder boundary) async {
    final box = tester.renderObject<RenderRepaintBoundary>(boundary);
    late ByteData bytes;
    late int width;
    await tester.runAsync(() async {
      final image = await box.toImage();
      width = image.width;
      bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      image.dispose();
    });
    return Pixels._(bytes, width, box.localToGlobal(Offset.zero));
  }

  /// The colour at a place on the screen.
  Color at(Offset place) {
    final local = place - _origin;
    final i = (local.dy.floor() * _width + local.dx.floor()) * 4;
    return Color.fromARGB(
      _bytes.getUint8(i + 3),
      _bytes.getUint8(i),
      _bytes.getUint8(i + 1),
      _bytes.getUint8(i + 2),
    );
  }
}

/// About the same colour: drawing over a soft line changes it a little.
Matcher looksLike(Color color, {double by = 6}) => predicate<Color>(
  (seen) =>
      ((seen.r - color.r) * 255).abs() <= by &&
      ((seen.g - color.g) * 255).abs() <= by &&
      ((seen.b - color.b) * 255).abs() <= by,
  'looks like $color',
);
