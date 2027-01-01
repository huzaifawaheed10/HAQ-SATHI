import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart'
    show OffsetLayer, RenderParagraph, TextBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/theme/framed_picture.dart';
import 'package:haqsathi/core/theme/haq_key.dart';
import 'package:haqsathi/core/theme/haq_well.dart';
import 'package:material_ui/material_ui.dart';

import 'design_frames.dart';

/// Shows each of [frames] on a small phone, in both languages, and checks that
/// everything fits, can be read and can be tapped. The frames are spread over
/// several test files, so that these run side by side.
void checkDesign(Iterable<DesignFrame> frames) {
  for (final frame in frames) {
    group(frame.name, () {
      for (final language in ['en', 'ur']) {
        for (final dark in [false, true]) {
          // A row that does not fit is an exception in Flutter; a text that
          // does not fit its lines ends in dots.
          testWidgets('fits a small phone and the largest text in $language, '
              '${dark ? 'dark' : 'light'}', (tester) async {
            await frame.pump(tester, locale: Locale(language), dark: dark);
            tester.view.devicePixelRatio = 1;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            final problems = <String>{};
            for (final (width, height, scale) in const [
              // Tall enough to lay out the whole page, then a short phone.
              (360.0, 4000.0, 1.0),
              (360.0, 4000.0, 1.3),
              (360.0, 8000.0, 2.0),
              (320.0, 4000.0, 1.0),
              (320.0, 8000.0, 2.0),
              (360.0, 640.0, 1.0),
              (360.0, 640.0, 1.3),
              (320.0, 640.0, 2.0),
            ]) {
              void window() {
                tester.view
                  ..devicePixelRatio = 1
                  ..physicalSize = Size(width, height);
                tester.platformDispatcher.textScaleFactorTestValue = scale;
              }

              // An open menu hangs on the place of its button, so the view is
              // opened anew.
              if (menuIsOpen()) {
                await tester.pumpWidget(const SizedBox());
                await frame.pump(
                  tester,
                  locale: Locale(language),
                  dark: dark,
                  window: window,
                );
              } else {
                window();
                await tester.pump();
              }
              final where = '(${width.round()} x ${height.round()}, $scale)';
              if (tester.takeException() case final thrown?) {
                problems.add('$where ${'$thrown'.split('\n').first}');
              }
              for (final (what, texts) in [
                (
                  'cut off',
                  [
                    for (final text in paragraphs(tester))
                      if (text.didExceedMaxLines) text.text.toPlainText(),
                    if (!frame.fromMaterial) ...tooLongForTheirField(tester),
                  ],
                ),
                ('broken', brokenWords(tester)),
                ('begins with a dot', leadingDots(tester)),
                ('too low', lowTexts(tester)),
                ('tight', tightLabels(tester)),
                ('over the edge', await lettersOverTheEdge(tester)),
              ]) {
                for (final text in texts) {
                  problems.add('$where $what: $text');
                }
              }
            }
            expect(problems.join('\n'), isEmpty);
            if (!frame.fromMaterial) expect(_notBoxed(), isEmpty);
          });
        }

        if (frame.fromMaterial) continue;
        testWidgets('is easy to tap and has room in $language', (tester) async {
          final semantics = tester.ensureSemantics();
          await frame.pump(tester, locale: Locale(language));
          tester.view
            ..devicePixelRatio = 1
            ..physicalSize = const Size(360, 4000);
          await tester.pump(const Duration(milliseconds: 400));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          expect(_crowded(tester), isEmpty);
          expect(_atTheEdge(tester), isEmpty);
          expect(_uneven(tester), isEmpty);
          expect(_sheetSides(tester), isEmpty);
          semantics.dispose();
        });
      }

      for (final dark in [
        if (!frame.fromMaterial) ...[false, true],
      ]) {
        testWidgets('can be read in ${dark ? 'dark' : 'light'} mode', (
          tester,
        ) async {
          await frame.pump(
            tester,
            locale: const Locale('en'),
            dark: dark,
            window: () => tester.view
              ..devicePixelRatio = 1
              ..physicalSize = const Size(390, 3000),
          );
          await tester.pump(const Duration(milliseconds: 400));
          await _loadPictures(tester);
          expect(await _faint(tester), isEmpty);
        });
      }

      testWidgets('keeps English text in its order in ur', (tester) async {
        await frame.pump(tester, locale: const Locale('ur'));
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(360, 4000);
        await tester.pump(const Duration(milliseconds: 400));
        expect(_scrambled(tester), isEmpty);
      });
    });
  }
}

/// All texts. A part of a long page that is kept and out of view has no size.
Iterable<RenderParagraph> paragraphs(WidgetTester tester) => tester
    .renderObjectList<RenderParagraph>(find.byType(RichText))
    .where((text) => !text.debugNeedsLayout);

/// What was typed and goes on behind the end of its field. Words to search for
/// may: they are not read again later.
List<String> tooLongForTheirField(WidgetTester tester) => [
  for (final field in tester.stateList<EditableTextState>(
    find.byType(EditableText),
  ))
    if (field.widget.textInputAction != TextInputAction.search &&
        field.renderEditable.maxLines == 1 &&
        field.renderEditable.maxScrollExtent > 0)
      field.renderEditable.plainText,
];

/// Words and numbers that are broken in two, because they have too little room.
List<String> brokenWords(WidgetTester tester) => [
  for (final text in paragraphs(tester))
    for (final word in _word.allMatches(text.text.toPlainText()))
      if (text.getBoxesForSelection(
            TextSelection(baseOffset: word.start, extentOffset: word.end),
          )
          case [final first, ...final more]
          when more.any(
            (box) => box.top - first.top > (first.bottom - first.top) / 2,
          ))
        word[0]!,
];

final _word = RegExp(r'[\p{L}\p{M}\p{N}]{2,}', unicode: true);

/// Texts with a line that begins with the dot between two of their parts. The
/// dot belongs to the end of the line before. One that a person typed is left
/// as it is.
List<String> leadingDots(WidgetTester tester) => [
  for (final text in paragraphs(tester))
    if ('·'.allMatches(text.text.toPlainText()).any((dot) {
      final before = text.text.toPlainText().substring(0, dot.start);
      if ('\u2068'.allMatches(before).length >
          '\u2069'.allMatches(before).length) {
        return false;
      }
      double? line(int at) => text
          .getBoxesForSelection(
            TextSelection(baseOffset: at, extentOffset: at + 1),
            // As high as the line, so that Urdu and Latin letters are alike.
            boxHeightStyle: ui.BoxHeightStyle.max,
          )
          .firstOrNull
          ?.top;
      if (dot.start < 2) return false;
      final (word, at) = (line(dot.start - 2), line(dot.start));
      return word != null && at != null && at > word + 1;
    }))
      text.text.toPlainText(),
];

/// Texts whose colour is too much like what is drawn behind them. WCAG asks for
/// a contrast of 4.5, and of 3 for large letters and icons. What cannot be used
/// yet may be paler.
Future<List<String>> _faint(WidgetTester tester) async {
  final view = tester.binding.renderViews.first;
  final (picture, width) = (await tester.runAsync(() async {
    final image = await (view.debugLayer! as OffsetLayer).toImage(
      view.paintBounds,
    );
    final data = await image.toByteData();
    final width = image.width;
    image.dispose();
    return (data!, width);
  }))!;
  final height = picture.lengthInBytes ~/ 4 ~/ width;

  final faint = <String>[];
  final page = Rect.fromLTWH(0, 0, width + .0, height + .0);
  for (final element in collectAllElementsFrom(onTop(), skipOffstage: true)) {
    if (element.widget is! RichText || _isOff(element)) continue;
    final text = element.renderObject! as RenderParagraph;
    if (text.debugNeedsLayout) continue;
    final place = text.getTransformTo(null);
    // A part that is kept while it is out of view has no place.
    if (place.determinant() == 0) continue;
    var at = 0;
    void visit(InlineSpan span, TextStyle above) {
      if (span is! TextSpan) {
        at++;
        return;
      }
      final style = above.merge(span.style);
      if (span.text case final words? when words.isNotEmpty) {
        // Colours that are nearly the same count together: how often, and the
        // sums of their parts.
        final behind = <int, List<int>>{};
        for (final box in text.getBoxesForSelection(
          TextSelection(baseOffset: at, extentOffset: at + words.length),
        )) {
          final area = MatrixUtils.transformRect(
            place,
            box.toRect(),
          ).intersect(page);
          for (var y = area.top.ceil(); y < area.bottom.floor(); y++) {
            for (var x = area.left.ceil(); x < area.right.floor(); x++) {
              final dot = picture.getUint32((y * width + x) * 4);
              final sums = behind.putIfAbsent(
                dot & 0xE0E0E000,
                () => [0, 0, 0, 0],
              );
              sums[0]++;
              for (var part = 1; part < 4; part++) {
                sums[part] += dot >> (32 - part * 8) & 0xFF;
              }
            }
          }
        }
        final size = style.fontSize!;
        final large =
            isIcon(text.text) ||
            size >= 24 ||
            size >= 18.66 && style.fontWeight!.value >= FontWeight.w700.value;
        final colours = behind.values.toList()
          ..sort((a, b) => b.first.compareTo(a.first));
        // The first that is not the letters themselves.
        final contrast = colours
            .map((sums) {
              final paper = Color.fromARGB(
                255,
                sums[1] ~/ sums[0],
                sums[2] ~/ sums[0],
                sums[3] ~/ sums[0],
              );
              return _contrast(paper, Color.alphaBlend(style.color!, paper));
            })
            .firstWhere((contrast) => contrast > 1.15, orElse: () => 1);
        if (colours.isNotEmpty && contrast < (large ? 3 : 4.5)) {
          final place = text.localToGlobal(Offset.zero);
          faint.add('${contrast.toStringAsFixed(2)} for "$words" at $place');
        }
        at += words.length;
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, style);
      }
    }

    visit(
      text.text,
      const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
    );
  }
  return faint;
}

double _contrast(Color one, Color other) {
  final light = [one.computeLuminance(), other.computeLuminance()]..sort();
  return (light[1] + .05) / (light[0] + .05);
}

/// Whether it belongs to something that cannot be pressed or changed now.
bool _isOff(Element element) {
  var off = false;
  element.visitAncestorElements((above) {
    off = switch (above.widget) {
      ButtonStyleButton(:final enabled) => !enabled,
      InputDecorator(:final decoration) => !decoration.enabled,
      IconButton(:final onPressed) => onPressed == null,
      Opacity(:final opacity) => opacity < 1,
      // The sign of a company, in its own colour.
      CircleAvatar() => true,
      _ => false,
    };
    return !off;
  });
  return off;
}

/// Numbers and English letters whose line is higher than the box they are in.
/// They stand too low in it, or lose their feet. Urdu is left out: its lines
/// are higher than what is drawn in them.
List<String> lowTexts(WidgetTester tester) => [
  for (final text in paragraphs(tester))
    if (text.text.toPlainText() case final words
        when words.contains(RegExp(r'^[ -~]+$')) &&
            text.textSize.height > text.size.height + 1)
      words,
];

/// Urdu letters that are drawn over the edge of their button or of their chip.
/// They reach further up and down than their lines do. [least] is how far from
/// the edge they have to stay.
Future<List<String>> lettersOverTheEdge(
  WidgetTester tester, {
  double least = 0,
}) async {
  final over = <String>[];
  final boxes = [
    for (final button in find.bySubtype<ButtonStyleButton>().evaluate())
      if (button.widget is! TextButton) (button, _keyOf(button).face),
    for (final chip in find.byType(HaqChip).evaluate()) (chip, rectOf(chip)),
  ];
  for (final (box, face) in boxes) {
    for (final part in collectAllElementsFrom(box, skipOffstage: true)) {
      if (part.widget case final RichText text
          when text.text.toPlainText().contains(_urduLetter)) {
        final drawn = await _drawn(
          tester,
          part.renderObject! as RenderParagraph,
        );
        final label = rectOf(part);
        final room = math.min(
          label.top + drawn.top - face.top,
          face.bottom - label.top - drawn.bottom,
        );
        if (room < least) {
          over.add('${text.text.toPlainText()} (${room.toStringAsFixed(1)})');
        }
      }
    }
  }
  return over;
}

final _urduLetter = RegExp('[\u0600-\u06FF]');

/// Where the letters of [text] begin and end, from the top of its box.
Future<({double top, double bottom})> _drawn(
  WidgetTester tester,
  RenderParagraph text,
) async {
  final key = (
    text.text.toPlainText(),
    text.text.style,
    text.textScaler,
    text.size.width,
  );
  if (_places[key] case final place?) return place;
  const around = 60.0;
  final painter = TextPainter(
    text: text.text,
    textAlign: text.textAlign,
    textDirection: text.textDirection,
    textScaler: text.textScaler,
    locale: text.locale,
  )..layout(minWidth: text.size.width, maxWidth: text.size.width);
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), const Offset(around, around));
  final width = (painter.width + 2 * around).ceil();
  final height = (painter.height + 2 * around).ceil();
  painter.dispose();
  final picture = recorder.endRecording();
  final bytes = (await tester.runAsync(() async {
    final image = await picture.toImage(width, height);
    final bytes = await image.toByteData();
    image.dispose();
    return bytes!;
  }))!;
  picture.dispose();
  bool anything(int row) => [
    for (var x = 0; x < width; x++)
      if (bytes.getUint8((row * width + x) * 4 + 3) > 90) x,
  ].isNotEmpty;
  final rows = [
    for (var y = 0; y < height; y++)
      if (anything(y)) y,
  ];
  return _places[key] = rows.isEmpty
      ? (top: 0, bottom: 0)
      : (top: rows.first - around, bottom: rows.last + 1 - around);
}

final _places = <Object, ({double top, double bottom})>{};

/// Labels that touch the top or the bottom of their button, as a second line
/// can. A text button has no edge to touch.
List<String> tightLabels(WidgetTester tester) {
  final tight = <String>[];
  for (final button in find.bySubtype<ButtonStyleButton>().evaluate()) {
    if (button.widget is TextButton) continue;
    final face = _keyOf(button).face;
    for (final part in collectAllElementsFrom(button, skipOffstage: true)) {
      if (part.widget case RichText(:final text) when !isIcon(text)) {
        final label = rectOf(part);
        if (label.top - face.top < 4 || face.bottom - label.bottom < 4) {
          tight.add(text.toPlainText());
        }
      }
    }
  }
  return tight;
}

/// The upper side of a button, and all of it that is drawn. A chosen one is
/// pressed in, and the others have their thickness below them.
({Rect face, Rect all}) _keyOf(Element button) {
  final material = collectAllElementsFrom(
    button,
    skipOffstage: true,
  ).firstWhere((part) => part.widget is Material);
  final box = rectOf(material);
  final shape = (material.widget as Material).shape;
  if (shape is! KeyShape) return (face: box, all: box);
  final KeyShape(:look, :down) = shape;
  final face = box.shift(Offset(0, look.low + look.depth * down));
  return (
    face: face,
    all: face.expandToInclude(box.shift(Offset(0, look.depth))),
  );
}

/// Fields that are not pressed into the paper with the design's round corners.
/// The six boxes of a code are drawn without the field that they are.
List<String> _notBoxed() => [
  for (final field in find.byType(InputDecorator).evaluate())
    if ((field.widget as InputDecorator).decoration.applyDefaults(
          Theme.of(field).inputDecorationTheme,
        )
        case final look when !(look.isCollapsed ?? false))
      if (look.border case WellBorder(:final borderRadius)
          when borderRadius == BorderRadius.circular(15) ||
              borderRadius == BorderRadius.circular(16))
        ...const <String>[]
      else
        look.labelText ?? look.hintText ?? '${look.label}',
];

/// Texts that start or end at the edge of the screen. In a row that scrolls
/// sideways one may.
List<String> _atTheEdge(WidgetTester tester) => [
  for (final text in find.byType(RichText).evaluate())
    if (rectOf(text) case final words
        when words.width > 0 && (words.left < 8 || words.right > 352))
      if (Scrollable.maybeOf(text, axis: Axis.horizontal) == null)
        (text.widget as RichText).text.toPlainText(),
];

/// Where [element] is drawn. The label of a field is drawn smaller than it is.
Rect rectOf(Element element) {
  final box = element.renderObject! as RenderBox;
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

/// The page, or what covers it: a menu, a dialog or a sheet.
Element onTop() => [
  if (_menu.evaluate().isNotEmpty)
    ...find.ancestor(of: _menu, matching: find.byType(Material)).evaluate(),
  for (final view in [Dialog, BottomSheet, Scaffold])
    ...find.byType(view).evaluate(),
].first;

/// The entries of the open menu.
final _menu = find.byWidgetPredicate((widget) => widget is PopupMenuItem);

/// Whether the three dots of a card or a page are open.
bool menuIsOpen() =>
    find.byType(HaqMenu).evaluate().isNotEmpty && _menu.evaluate().isNotEmpty;

/// Waits for the pictures on the page. One that arrives while the screen is
/// copied leaves the copy black.
Future<void> _loadPictures(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.bySubtype<Widget>().evaluate().toList()) {
      final image = switch (element.widget) {
        Image(:final image) => image,
        DecoratedBox(decoration: FramedPicture(:final image)) => image,
        _ => null,
      };
      if (image == null) continue;
      await precacheImage(
        image,
        element,
        // A moving one only comes with the next frame.
      ).timeout(const Duration(milliseconds: 500), onTimeout: () {});
    }
  });
  await tester.pump();
}

enum _Kind { text, box, button }

final class _Item {
  _Item(this.kind, this.name, this.rect, this.parent);
  final _Kind kind;
  final String name;
  final Rect rect;
  final _Item? parent;

  bool isInside(_Item other) =>
      parent != null && (parent == other || parent!.isInside(other));
}

const _room = {
  (_Kind.text, _Kind.box): 4,
  (_Kind.box, _Kind.text): 4,
  (_Kind.text, _Kind.button): 3,
  (_Kind.button, _Kind.text): 3,
  (_Kind.button, _Kind.button): 3,
  (_Kind.button, _Kind.box): 4,
  (_Kind.box, _Kind.button): 4,
  (_Kind.box, _Kind.box): 6,
};

/// Where the texts of a sheet begin, unless it is as far from its side as on a
/// page.
List<String> _sheetSides(WidgetTester tester) {
  final sheets = find.byType(BottomSheet).evaluate();
  if (sheets.isEmpty) return const [];
  final sheet = rectOf(sheets.first);
  final texts = [
    for (final text
        in find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(RichText),
            )
            .evaluate())
      if (rectOf(text) case final at when !at.isEmpty) at,
  ];
  final left = texts.map((at) => at.left).reduce(math.min) - sheet.left;
  final right = sheet.right - texts.map((at) => at.right).reduce(math.max);
  final side = Directionality.of(sheets.first) == TextDirection.ltr
      ? left
      : right;
  return [if ((side - 20).abs() > .5) 'begins at $side'];
}

/// Neighbours, one above the other, with too little room between them: letters,
/// buttons with their thickness, and what has a colour of its own, such as a
/// field, a label or a name plate.
List<String> _crowded(WidgetTester tester) {
  final items = <_Item>[];
  void visit(Element element, _Item? parent) {
    final widget = element.widget;
    // Only its three dots are drawn, not the area to tap around them.
    if (widget is HaqMenu) return;
    // What cannot be seen, as the field that lies over the boxes of a code.
    if (widget case Opacity(opacity: 0)) return;
    final kind = switch (widget) {
      // An icon is a letter of the icon font.
      RichText(:final text) when !isIcon(text) => _Kind.text,
      InputDecorator() || HaqPlate() || EntryLanguagePill() => _Kind.box,
      DecoratedBox(decoration: BoxDecoration(:final color?)) when color.a > 0 =>
        _Kind.box,
      TextButton() => null,
      ButtonStyleButton() => _Kind.button,
      _ => null,
    };
    if (kind != null) {
      final text = widget is RichText
          ? widget.text.toPlainText()
          : '${widget.runtimeType}';
      parent = _Item(
        kind,
        text.substring(0, math.min(30, text.length)),
        kind == _Kind.button ? _keyOf(element).all : rectOf(element),
        parent,
      );
      items.add(parent);
    }
    // Its two halves lie on what is drawn behind them.
    if (widget is EntryLanguagePill) return;
    element.visitChildren((child) => visit(child, parent));
  }

  visit(onTop(), null);

  return [
    for (final above in items)
      for (final below in items)
        if (above.rect.top < below.rect.top &&
            math.min(above.rect.right, below.rect.right) -
                    math.max(above.rect.left, below.rect.left) >
                1 &&
            !above.isInside(below) &&
            !below.isInside(above))
          if (_room[(above.kind, below.kind)] case final room?
              // 3.9999999999 is 4.
              when below.rect.top - above.rect.bottom < room - .01)
            '${(below.rect.top - above.rect.bottom).toStringAsFixed(1)} dp '
                'from "${above.name}" to "${below.name}"',
  ];
}

/// Cards next to each other that do not start and end together.
List<String> _uneven(WidgetTester tester) {
  final cards = [
    for (final card in find.byType(HaqSection).evaluate())
      if (card.renderObject case final RenderBox box)
        box.localToGlobal(Offset.zero) & box.size,
  ];
  return [
    for (final left in cards)
      for (final right in cards)
        if (left.right <= right.left &&
            left.top < right.bottom &&
            right.top < left.bottom &&
            ((left.top - right.top).abs() > .5 ||
                (left.bottom - right.bottom).abs() > .5))
          '$left and $right',
  ];
}

typedef _Boxes = List<TextBox> Function(TextSelection selection);

/// English words, with the numbers and signs that belong to them, that are not
/// drawn from left to right.
List<String> _scrambled(WidgetTester tester) {
  bool leftToRight(_Boxes boxesOf, int start, int end) {
    Rect? last;
    for (var i = start; i < end; i++) {
      final boxes = boxesOf(TextSelection(baseOffset: i, extentOffset: i + 1));
      if (boxes.isEmpty) continue;
      final box = boxes.first.toRect();
      final sameLine =
          last != null &&
          (box.center.dy - last.center.dy).abs() < box.height / 2;
      if (sameLine && box.left < last.left) return false;
      last = box;
    }
    return true;
  }

  final texts = <(String, _Boxes)>[
    for (final paragraph in paragraphs(tester))
      (paragraph.text.toPlainText(), paragraph.getBoxesForSelection),
    // Text that can be selected is a field that cannot be edited.
    for (final field in tester.stateList<EditableTextState>(
      find.byWidgetPredicate(
        (widget) => widget is EditableText && widget.readOnly,
      ),
    ))
      (field.widget.controller.text, field.renderEditable.getBoxesForSelection),
  ];
  return [
    for (final (text, boxesOf) in texts)
      for (final run in RegExp(r'[A-Za-z0-9#+“"][ -~“”]*').allMatches(text))
        if (run[0]!.trimRight() case final words
            when words.contains(RegExp('[A-Za-z]')) &&
                !leftToRight(boxesOf, run.start, run.start + words.length))
          words,
  ];
}

bool isIcon(InlineSpan text) => switch (text.style?.fontFamily) {
  final font? => font.contains('MaterialIcons') || font.contains('HaqIcons'),
  null => false,
};
