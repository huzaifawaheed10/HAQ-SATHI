import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// A picture whose frame keeps its size while its middle fills the rest.
///
/// A [DecorationImage] with a `centerSlice` does the same, but Android draws
/// its nine parts with soft edges, and what is behind them shows as light
/// lines. Here they are one net, without edges inside.
@immutable
class FramedPicture extends Decoration {
  const FramedPicture({
    required this.image,
    required this.scale,
    required this.frame,
  });

  final ImageProvider image;

  /// How many dots of the picture are one dp.
  final double scale;

  /// What keeps its size at each side, in dp.
  final EdgeInsets frame;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _FramedPainter(this, onChanged);

  @override
  bool operator ==(Object other) =>
      other is FramedPicture &&
      other.image == image &&
      other.scale == scale &&
      other.frame == frame;

  @override
  int get hashCode => Object.hash(image, scale, frame);
}

class _FramedPainter extends BoxPainter {
  _FramedPainter(this._picture, super.onChanged);
  final FramedPicture _picture;
  late final _listener = ImageStreamListener(_arrived);
  ImageStream? _stream;
  ImageInfo? _shown;

  void _arrived(ImageInfo image, bool atOnce) {
    _shown?.dispose();
    _shown = image;
    if (!atOnce) onChanged?.call();
  }

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final stream = _picture.image.resolve(configuration);
    if (stream.key != _stream?.key) {
      stream.addListener(_listener);
      _stream?.removeListener(_listener);
      _stream = stream;
    }
    final image = _shown?.image;
    if (image == null) return;
    final box = offset & configuration.size!;
    final frame = _picture.frame;
    final dots = frame * _picture.scale;
    final net = _net(
      across: [
        (box.left, 0),
        (box.left + frame.left, dots.left),
        (box.right - frame.right, image.width - dots.right),
        (box.right, image.width.toDouble()),
      ],
      down: [
        (box.top, 0),
        (box.top + frame.top, dots.top),
        (box.bottom - frame.bottom, image.height - dots.bottom),
        (box.bottom, image.height.toDouble()),
      ],
    );
    final colors = ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.medium,
    );
    canvas.drawVertices(net, BlendMode.srcOver, Paint()..shader = colors);
    net.dispose();
    colors.dispose();
  }

  /// Nine fields between four lines each way. Each line has its place on the
  /// screen and its dot in the picture.
  static ui.Vertices _net({
    required List<(double, double)> across,
    required List<(double, double)> down,
  }) => ui.Vertices.raw(
    VertexMode.triangles,
    Float32List.fromList([
      for (final (y, _) in down)
        for (final (x, _) in across) ...[x, y],
    ]),
    textureCoordinates: Float32List.fromList([
      for (final (_, y) in down)
        for (final (_, x) in across) ...[x, y],
    ]),
    indices: Uint16List.fromList([
      for (var row = 0; row < 3; row++)
        for (var at = row * 4; at < row * 4 + 3; at++) ...[
          at, at + 1, at + 4, //
          at + 1, at + 5, at + 4,
        ],
    ]),
  );

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _shown?.dispose();
    super.dispose();
  }
}
