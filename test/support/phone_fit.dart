import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/haq_picture.dart';
import 'package:haqsathi/app/widgets/profile_button.dart';
import 'package:haqsathi/features/discovery/presentation/categories.dart';
import 'package:haqsathi/features/rights/presentation/bookshelf.dart';
import 'package:material_ui/material_ui.dart';

import 'design_checks.dart';
import 'design_frames.dart';
import 'feature_test_harness.dart';

/// The phone that the app is shown on, in dp: 720 x 1650 dots at 320 dpi. The
/// clock stands above the app, and Android's three buttons lie below it.
const phoneSize = Size(360, 825);
const clockBar = 34.0;
const buttonBar = 48.0;

/// The keyboard with its row of words, and the three buttons under it.
const keyboardBar = 330.0;

/// Shows each of [frames] on this phone, at rest, scrolled to its end and with
/// the keyboard, in both languages and three text sizes, and checks that
/// nothing is cut, covered or out of reach.
void checkFit(Iterable<DesignFrame> frames) {
  for (final frame in frames) {
    for (final language in ['en', 'ur']) {
      testWidgets('${frame.name} fits the phone in $language', (tester) async {
        final problems = <String>{};
        for (final scale in [1.0, 1.3, 2.0]) {
          await tester.pumpWidget(const SizedBox());
          await frame.pump(tester, locale: Locale(language));
          if (menuIsOpen()) {
            await tester.pumpWidget(const SizedBox());
            await frame.pump(
              tester,
              locale: Locale(language),
              window: () => usePhone(tester, scale: scale),
            );
          } else {
            usePhone(tester, scale: scale);
          }
          await settle(tester);

          void check(String when, Iterable<String> found) {
            if (tester.takeException() case final thrown?) {
              problems.add('$scale $when: ${'$thrown'.split('\n').first}');
            }
            for (final problem in found) {
              problems.add('$scale $when: $problem');
            }
          }

          Iterable<String> all() => [
            for (final text in paragraphs(tester))
              if (text.didExceedMaxLines) 'cut off: ${text.text.toPlainText()}',
            for (final word in brokenWords(tester)) 'broken: $word',
            for (final text in leadingDots(tester)) 'begins with a dot: $text',
            for (final text in lowTexts(tester)) 'too low: $text',
            for (final text in tightLabels(tester)) 'tight: $text',
            ...outOfPlace(tester),
          ];
          check('at rest', all());
          check('at rest', [
            for (final text in await lettersOverTheEdge(tester))
              'over the edge: $text',
          ]);
          if (!frame.fromMaterial) {
            check('at rest', await _covered(tester));
            check('at rest', _sideways(tester));
          }
          await scrollToEnd(tester);
          check('at its end', all());
          if (!frame.fromMaterial) await _type(tester, check);
        }
        expect(problems.join('\n'), isEmpty);
      });
    }
  }
}

/// Gives the test the screen of the phone.
void usePhone(WidgetTester tester, {double scale = 1}) {
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = phoneSize * 2;
  closeKeyboard(tester);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void openKeyboard(WidgetTester tester) => tester.view
  ..padding = const FakeViewPadding(top: clockBar * 2)
  ..viewPadding = const FakeViewPadding(
    top: clockBar * 2,
    bottom: buttonBar * 2,
  )
  ..viewInsets = const FakeViewPadding(bottom: keyboardBar * 2);

void closeKeyboard(WidgetTester tester) => tester.view
  ..padding = const FakeViewPadding(top: clockBar * 2, bottom: buttonBar * 2)
  ..viewPadding = const FakeViewPadding(
    top: clockBar * 2,
    bottom: buttonBar * 2,
  )
  ..viewInsets = FakeViewPadding.zero;

/// Every list on top that moves up and down, to its end. How long a list is
/// becomes known only on the way: the first guess can lie behind the end.
Future<void> scrollToEnd(WidgetTester tester) async {
  for (var turn = 0; turn < 40; turn++) {
    final open = [
      for (final list in _lists(tester))
        if (list.position case final place
            when place.hasContentDimensions &&
                (place.pixels - place.maxScrollExtent).abs() > .5)
          place,
    ];
    if (open.isEmpty) return;
    for (final place in open) {
      place.jumpTo(place.maxScrollExtent);
    }
    await tester.pump();
  }
}

List<ScrollableState> _lists(WidgetTester tester) => [
  for (final element in collectAllElementsFrom(onTop(), skipOffstage: true))
    if (element case StatefulElement(state: final ScrollableState list)
        when axisDirectionToAxis(list.axisDirection) == Axis.vertical &&
            element.findAncestorWidgetOfExactType<EditableText>() == null)
      list,
];

/// What can be seen of [box]: a list cuts off what is above and below it.
Rect? seen(RenderBox box) {
  if (!box.attached || !box.hasSize) return null;
  var rect = MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
  RenderObject child = box;
  for (var above = box.parent; above != null; above = above.parent) {
    if (above.describeApproximatePaintClip(child) case final clip?) {
      rect = rect.intersect(
        MatrixUtils.transformRect(above.getTransformTo(null), clip),
      );
      if (rect.width <= .5 || rect.height <= .5) return null;
    }
    child = above;
  }
  return rect;
}

/// Texts and buttons under the clock, under the phone's own buttons, or beside
/// the page. The keyboard may cover the tabs.
List<String> outOfPlace(WidgetTester tester, {double bottom = buttonBar}) {
  final onTopOfAll = collectAllElementsFrom(onTop(), skipOffstage: true);
  // The strip of the page does nothing for a sheet over it.
  final hasStrip = onTopOfAll.any((element) => element.widget is FieldStrip);
  return [
    for (final element in onTopOfAll)
      if (_nameOf(element) case final name?)
        if (element.renderObject case final RenderBox box
            when bottom == buttonBar ||
                element.findAncestorWidgetOfExactType<NavigationBar>() == null)
          if (seen(box) case final rect?) ...[
            // What has scrolled up goes behind the strip under the clock.
            if (rect.top < clockBar - .5 && !hasStrip) 'under the clock: $name',
            if (rect.bottom > phoneSize.height - bottom + .5)
              'under the buttons of the phone: $name '
                  '(${rect.bottom.round()})',
            if ((rect.left < -.5 || rect.right > phoneSize.width + .5) &&
                Scrollable.maybeOf(element, axis: Axis.horizontal) == null)
              'beside the page: $name',
          ],
  ];
}

/// The words of a text or of a button; null for what is neither.
String? _nameOf(Element element) => switch (element.widget) {
  RichText(:final text) => isIcon(text) ? null : _short(text.toPlainText()),
  ButtonStyleButton() || Switch() || Slider() => _wordsIn(element),
  _ => null,
};

String _short(String text) =>
    text.substring(0, math.min(40, text.length)).replaceAll('\n', ' ');

String _wordsIn(Element element) => [
  for (final part in collectAllElementsFrom(element, skipOffstage: true))
    if (part.widget case RichText(:final text) when !isIcon(text))
      _short(text.toPlainText()),
  '${element.widget.runtimeType}',
].first;

/// Texts of the page's field that lie on what its picture shows. Where the
/// picture is clear, a text may stand.
Future<List<String>> _covered(WidgetTester tester) async {
  final pictures = <(Uint8List, Rect)>[];
  for (final field in find.byType(PageField).evaluate()) {
    for (final part in collectAllElementsFrom(field, skipOffstage: true)) {
      if (part.widget case HaqPicture(:final name)
          when part.findAncestorWidgetOfExactType<Categories>() == null &&
              // The number of new notices lies on the medal.
              part.findAncestorWidgetOfExactType<ProfileButton>() == null) {
        pictures.add((await _shown(tester, name), rectOf(part)));
      }
    }
  }
  return [
    for (final field in find.byType(PageField).evaluate())
      for (final part in collectAllElementsFrom(field, skipOffstage: true))
        if (part.widget case RichText(:final text) when !isIcon(text))
          if (part.renderObject case final RenderParagraph words)
            for (final line in words.getBoxesForSelection(
              TextSelection(
                baseOffset: 0,
                extentOffset: text.toPlainText().length,
              ),
            ))
              for (final (shown, place) in pictures)
                if (_onPicture(
                      MatrixUtils.transformRect(
                        words.getTransformTo(null),
                        line.toRect(),
                      ),
                      shown,
                      place,
                    )
                    case final count when count > 1)
                  'under the picture: ${_short(text.toPlainText())} '
                      '($count dp)',
  ];
}

/// How many dp of a line, from side to side, lie on what a picture shows.
int _onPicture(Rect line, Uint8List shown, Rect place) {
  final both = line.intersect(place);
  if (both.isEmpty) return 0;
  return [
    for (var x = both.left + .5; x < both.right; x++)
      if ([
            for (var y = both.top + .5; y < both.bottom; y++)
              if (shown[((y - place.top) / place.height * _dots).floor() *
                          _dots +
                      ((x - place.left) / place.width * _dots).floor()] >
                  // A shadow is no part of the object.
                  128)
                y,
          ].length >
          1)
        x,
  ].length;
}

/// How strong each dot of a picture is, in [_dots] rows of [_dots].
Future<Uint8List> _shown(WidgetTester tester, String name) async =>
    _pictures[name] ??= (await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(
        File('assets/images/$name.webp').readAsBytesSync(),
        targetWidth: _dots,
        targetHeight: _dots,
      );
      final image = (await codec.getNextFrame()).image;
      final bytes = (await image.toByteData())!;
      image.dispose();
      return Uint8List.fromList([
        for (var dot = 0; dot < _dots * _dots; dot++)
          bytes.getUint8(dot * 4 + 3),
      ]);
    }))!;
const _dots = 160;
final _pictures = <String, Uint8List>{};

/// Rows that can be moved sideways. The categories and the shelf are made so.
List<String> _sideways(WidgetTester tester) => [
  for (final element in collectAllElementsFrom(onTop(), skipOffstage: true))
    if (element case StatefulElement(state: final ScrollableState row)
        when axisDirectionToAxis(row.axisDirection) == Axis.horizontal &&
            element.findAncestorWidgetOfExactType<EditableText>() == null &&
            element.findAncestorWidgetOfExactType<Categories>() == null &&
            element.findAncestorWidgetOfExactType<Bookshelf>() == null &&
            row.position.hasContentDimensions &&
            row.position.maxScrollExtent > 0)
      'moves sideways: ${_wordsIn(element)}',
];

/// Opens the keyboard for each field and looks whether the field, and every
/// button at the end of the page, can still be seen.
Future<void> _type(
  WidgetTester tester,
  void Function(String when, Iterable<String> found) check,
) async {
  final fields = [
    for (final element in collectAllElementsFrom(onTop(), skipOffstage: true))
      if (element.widget case EditableText(readOnly: false)) element,
  ];
  for (final field in fields) {
    if (!field.mounted) continue;
    final state = (field as StatefulElement).state as EditableTextState;
    final label = _labelOf(field);
    final box = field.findAncestorWidgetOfExactType<InputDecorator>();
    final shown = box == null
        ? field
        : tester.element<Element>(find.byWidget(box));
    for (final (from, side) in [('below', 1.0), ('above', 0.0)]) {
      if (!shown.mounted) break;
      await Scrollable.ensureVisible(shown, alignment: side);
      await tester.pump();
      if (from == 'above') await scrollToEnd(tester);
      if (!field.mounted) break;
      await tester.showKeyboard(find.byWidget(state.widget));
      openKeyboard(tester);
      // A dialog makes room for it in 100 ms.
      for (var i = 0; i < 4; i++) {
        await settle(tester);
      }
      final space = phoneSize.height - keyboardBar;
      final whole = rectOf(shown);
      final part = seen(shown.renderObject! as RenderBox);
      // In large letters a field can be higher than what a dialog has left.
      final room = Scrollable.of(shown).position.viewportDimension;
      final needed = whole.height + 16 <= room - clockBar ? whole.height : 48;
      check('typing in $label', [
        if (part == null ||
            part.bottom > space + .5 ||
            part.top < clockBar - .5)
          'the field, coming from $from, is hidden '
              '(${whole.top.round()} to ${whole.bottom.round()})'
        else if (part.height < needed - 1)
          'the field, coming from $from, is cut '
              '(${part.height.round()} of ${whole.height.round()})',
      ]);
      await scrollToEnd(tester);
      check(
        'typing in $label, at the end',
        outOfPlace(tester, bottom: keyboardBar),
      );
      closeKeyboard(tester);
      state.widget.focusNode.unfocus();
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
    }
  }
}

String _labelOf(Element field) {
  final named = field.findAncestorWidgetOfExactType<InputDecorator>();
  final look = named?.decoration;
  return look?.labelText ?? look?.hintText ?? 'a field';
}
