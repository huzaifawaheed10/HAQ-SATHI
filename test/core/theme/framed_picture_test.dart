import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/theme/framed_picture.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pixels.dart';

const _red = Color(0xFFCC1111);
const _blue = Color(0xFF1111CC);
const _behind = Color(0xFF11CC11);

/// A picture of 30 x 30 dots: a red frame of 10 dots around a blue middle.
final class _Picture extends ImageProvider<_Picture> {
  const _Picture();

  @override
  Future<_Picture> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_Picture key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(SynchronousFuture(_info()));
}

ImageInfo _info() {
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawRect(const Rect.fromLTWH(0, 0, 30, 30), Paint()..color = _red)
    ..drawRect(const Rect.fromLTWH(10, 10, 10, 10), Paint()..color = _blue);
  return ImageInfo(image: recorder.endRecording().toImageSync(30, 30));
}

/// The same picture, which comes when [file] is read.
final class _Later extends ImageProvider<_Later> {
  const _Later(this.file);
  final Completer<ImageInfo> file;

  @override
  Future<_Later> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_Later key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(file.future);
}

/// The open book, its cover and the name plates of the design.
void main() {
  testWidgets('the frame keeps its size, the middle fills the rest, and '
      'nothing behind shows', (tester) async {
    await tester.pumpWidget(
      const Center(
        child: RepaintBoundary(
          key: Key('picture'),
          child: ColoredBox(
            color: _behind,
            child: SizedBox(
              width: 90,
              height: 60,
              child: DecoratedBox(
                decoration: FramedPicture(
                  image: _Picture(),
                  // Two dots of the picture are one dp.
                  scale: 2,
                  frame: EdgeInsets.all(5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final picture = find.byKey(const Key('picture'));
    final pixels = await Pixels.of(tester, picture);
    final from = tester.getTopLeft(picture);
    for (var y = 0; y < 60; y++) {
      for (var x = 0; x < 90; x++) {
        final seen = pixels.at(from + Offset(x + .5, y + .5));
        expect(
          seen.g * 255,
          lessThan(0x20),
          reason: 'what is behind shows at $x, $y',
        );
        // The two colours run into each other for half a dot, which is large in
        // the middle.
        final frame = x < 4 || x > 85 || y < 4 || y > 55;
        final middle = x > 9 && x < 80 && y > 8 && y < 51;
        if (!frame && !middle) continue;
        expect(seen, looksLike(middle ? _blue : _red), reason: '$x, $y');
      }
    }
  });

  testWidgets('a picture that comes later is shown as soon as it is there', (
    tester,
  ) async {
    final file = Completer<ImageInfo>();
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          key: const Key('picture'),
          child: ColoredBox(
            color: _behind,
            child: SizedBox(
              width: 90,
              height: 60,
              child: DecoratedBox(
                decoration: FramedPicture(
                  image: _Later(file),
                  scale: 2,
                  frame: const EdgeInsets.all(5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final picture = find.byKey(const Key('picture'));
    Future<Color> middle() async =>
        (await Pixels.of(tester, picture)).at(tester.getCenter(picture));
    expect(await middle(), looksLike(_behind));

    file.complete(_info());
    await tester.pumpAndSettle();
    expect(await middle(), looksLike(_blue));
  });

  test('no page stretches a picture in nine parts, which Android draws with '
      'light lines between them', () {
    expect([
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          if (file.readAsStringSync().contains('centerSlice:')) file.path,
    ], isEmpty);
  });
}
