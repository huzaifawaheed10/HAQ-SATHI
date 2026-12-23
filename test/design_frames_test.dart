import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph, TextBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/app/widgets/feedback_states.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import 'support/design_frames.dart';
import 'support/feature_test_harness.dart';

/// Every screen of the design on a small phone, in both languages, and what
/// the app shows besides.
void main() {
  setUpAll(loadAppFonts);

  for (final frame in [...designFrames, ...otherViews]) {
    group(frame.name, () {
      for (final language in ['en', 'ur']) {
        for (final dark in [false, true]) {
          // A row that does not fit is an exception in Flutter; a text that
          // does not fit its lines ends in dots.
          testWidgets('fits 360 dp in $language, ${dark ? 'dark' : 'light'}', (
            tester,
          ) async {
            await frame.pump(tester, locale: Locale(language), dark: dark);
            tester.view.devicePixelRatio = 1;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            for (final (height, scale) in const [
              // Tall enough to lay out the whole page, then a short phone.
              (4000.0, 1.0),
              (4000.0, 1.3),
              (640.0, 1.0),
              (640.0, 1.3),
            ]) {
              tester.view.physicalSize = Size(360, height);
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              await tester.pump();
              final reason = 'height $height, text scale $scale';
              expect(tester.takeException(), isNull, reason: reason);
              expect(
                [
                  for (final text in _paragraphs(tester))
                    if (text.didExceedMaxLines) text.text.toPlainText(),
                ],
                isEmpty,
                reason: 'cut off at $reason',
              );
              expect(_low(tester), isEmpty, reason: 'too low at $reason');
              expect(_tight(tester), isEmpty, reason: 'tight at $reason');
            }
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
          semantics.dispose();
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

  /// A frame, in Urdu if nothing else is asked for, on the small phone.
  Future<void> show(
    WidgetTester tester,
    String number, {
    String language = 'ur',
    bool dark = false,
  }) async {
    await designFrames
        .firstWhere((frame) => frame.name.startsWith(number))
        .pump(tester, locale: Locale(language), dark: dark);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 4000);
    await tester.pump();
  }

  group('next to Urdu words, reads in the right order:', () {
    /// [parts] of one line, from left to right.
    void readsInOrder(WidgetTester tester, Finder text, List<String> parts) {
      final left = [
        for (final part in parts) drawnLeft(tester, text.first, part),
      ];
      expect(left, [...left]..sort(), reason: 'drawn at $left for $parts');
    }

    testWidgets('the emergency contact number', (tester) async {
      await show(tester, 'S08');
      readsInOrder(tester, find.textContaining('ایمرجنسی رابطہ:'), [
        '0300',
        '0000001',
      ]);
    });

    testWidgets('the English emergency steps', (tester) async {
      await show(tester, 'S08');
      final step = tester.renderObject<RenderParagraph>(
        find.textContaining('police station.'),
      );
      expect(step.textDirection, TextDirection.ltr);
    });

    testWidgets('the date and the words of a request', (tester) async {
      await show(tester, 'S03');
      final now = DateTime.now();
      readsInOrder(tester, find.textContaining('نیا · '), [
        '${now.day}',
        DateFormat('MMM').format(now),
      ]);
      // Its full stop stays at the end of the sentence.
      readsInOrder(tester, find.textContaining('My landlord'), [
        'deposit',
        '.',
      ]);
    });

    for (final number in ['S11', 'S13']) {
      testWidgets('the date of an admin action on $number', (tester) async {
        await show(tester, number);
        final date = DateTime.now().subtract(const Duration(days: 1));
        readsInOrder(
          tester,
          find.textContaining(DateFormat('d MMM yyyy').format(date)),
          ['${date.day}', DateFormat('MMM').format(date), '${date.year}'],
        );
      });
    }

    testWidgets('the completed cases on Earnings', (tester) async {
      await show(tester, 'S05');
      readsInOrder(tester, find.textContaining(' / '), ['2', '4']);
    });

    testWidgets('the licence number the admin checks', (tester) async {
      await show(tester, 'S12');
      readsInOrder(tester, find.textContaining('1123'), ['2018', '1123']);
    });

    for (final language in ['en', 'ur']) {
      testWidgets("the lawyer's own licence number in $language", (
        tester,
      ) async {
        await show(tester, 'S06', language: language);
        readsInOrder(tester, find.textContaining('1123'), ['2018', '1123']);
      });
    }
  });

  for (final language in ['en', 'ur']) {
    testWidgets('each summary of an article keeps its own direction in '
        '$language', (tester) async {
      await otherViews
          .firstWhere((view) => view.name == 'S07 article')
          .pump(tester, locale: Locale(language));
      TextDirection of(String words) => tester
          .renderObject<RenderParagraph>(find.textContaining(words).last)
          .textDirection;
      expect(of('It is not legal text.'), TextDirection.ltr);
      expect(of('یہ قانونی متن نہیں۔'), TextDirection.rtl);
    });
  }

  testWidgets('the offline notice can be read in dark mode', (tester) async {
    await show(tester, 'S22', dark: true);
    final notice = find.descendant(
      of: find.byType(HaqOfflineBanner),
      matching: find.byType(RichText),
    );
    final ink = tester.widget<RichText>(notice.last).text.style!.color!;
    final paper =
        (tester
                    .widget<Container>(
                      find.descendant(
                        of: find.byType(HaqOfflineBanner),
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as BoxDecoration)
            .color!;
    final light = [ink.computeLuminance(), paper.computeLuminance()]..sort();
    // The WCAG contrast for body text.
    expect((light[1] + .05) / (light[0] + .05), greaterThan(4.5));
  });

  testWidgets('Settings is a card like the others', (tester) async {
    await show(tester, 'S16');
    expect(
      find.ancestor(of: find.text('ترتیبات'), matching: find.byType(EntryCard)),
      findsOneWidget,
    );
  });

  testWidgets('steps are numbered in the same colours on every screen', (
    tester,
  ) async {
    (Color?, Color?) circle() {
      final number = find.text('1');
      return (
        tester
            .widgetList<DecoratedBox>(
              find.ancestor(of: number, matching: find.byType(DecoratedBox)),
            )
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .firstWhere((decoration) => decoration.shape == BoxShape.circle)
            .color,
        tester.renderObject<RenderParagraph>(number).text.style?.color,
      );
    }

    await show(tester, 'S18', language: 'en');
    final before = circle();
    await tester.pumpWidget(const SizedBox());
    await show(tester, 'S25', language: 'en');
    expect(circle(), before);
  });

  for (final (language, outer) in [('en', 'اردو'), ('ur', 'EN')]) {
    testWidgets('the language switch is easy to use in $language', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await designFrames.first.pump(tester, locale: Locale(language));
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(360, 640);
      await tester.pump();
      Rect half(String label) => tester.getRect(
        find
            .ancestor(of: find.text(label), matching: find.byType(DecoratedBox))
            .last,
      );
      expect(language == 'en' ? 360 - half(outer).right : half(outer).left, 16);
      // One pill: its halves meet without a step.
      expect(half('EN').top, half('اردو').top);
      expect(half('EN').bottom, half('اردو').bottom);
      expect(half('EN').right, half('اردو').left);
      for (final label in ['EN', 'اردو']) {
        // Measured here: the guideline above leaves out what touches the edge
        // of the screen, as this does.
        final area = tester.getSize(
          find
              .ancestor(of: find.text(label), matching: find.byType(InkWell))
              .first,
        );
        expect(area.shortestSide, greaterThanOrEqualTo(48), reason: label);
      }
      for (final (label, selected) in [
        ('EN', language == 'en'),
        ('اردو', language == 'ur'),
      ]) {
        // Read once, with its state.
        expect(
          tester.getSemantics(find.text(label)),
          isSemantics(label: label, isButton: true, isSelected: selected),
        );
      }
      semantics.dispose();
    });
  }
}

Iterable<RenderParagraph> _paragraphs(WidgetTester tester) =>
    tester.renderObjectList<RenderParagraph>(find.byType(RichText));

/// Numbers and English letters whose line is higher than the box they are in.
/// They stand too low in it, or lose their feet. Urdu is left out: its lines
/// are higher than what is drawn in them.
List<String> _low(WidgetTester tester) => [
  for (final text in _paragraphs(tester))
    if (text.text.toPlainText() case final words
        when words.contains(RegExp(r'^[ -~]+$')) &&
            text.textSize.height > text.size.height + 1)
      words,
];

/// Labels that touch the top or the bottom of their button, as a second line
/// can. A text button has no edge to touch.
List<String> _tight(WidgetTester tester) {
  final tight = <String>[];
  for (final button in find.bySubtype<ButtonStyleButton>().evaluate()) {
    if (button.widget is TextButton) continue;
    final parts = collectAllElementsFrom(button, skipOffstage: true).toList();
    final shape = _rectOf(parts.firstWhere((part) => part.widget is Material));
    for (final part in parts) {
      if (part.widget case RichText(:final text) when !_isIcon(text)) {
        final label = _rectOf(part);
        if (label.top - shape.top < 4 || shape.bottom - label.bottom < 4) {
          tight.add(text.toPlainText());
        }
      }
    }
  }
  return tight;
}

/// Texts that start or end at the edge of the screen.
List<String> _atTheEdge(WidgetTester tester) => [
  for (final text in find.byType(RichText).evaluate())
    if (_rectOf(text) case final words
        when words.width > 0 && (words.left < 8 || words.right > 352))
      (text.widget as RichText).text.toPlainText(),
];

/// Where [element] is drawn. The label of a field is drawn smaller than it is.
Rect _rectOf(Element element) {
  final box = element.renderObject! as RenderBox;
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

enum _Kind { text, box, button, chip }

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
  (_Kind.text, _Kind.chip): 4,
  (_Kind.chip, _Kind.text): 4,
  (_Kind.button, _Kind.box): 4,
  (_Kind.box, _Kind.button): 4,
  (_Kind.box, _Kind.box): 8,
};

/// Neighbours, one above the other, with too little room between them. Letters
/// need 4 dp to a card, a field, a bar or a chip, and those but the chip need 8
/// dp to each other. A button draws 4 dp less than the area it can be tapped in.
List<String> _crowded(WidgetTester tester) {
  final items = <_Item>[];
  void visit(Element element, _Item? parent) {
    final widget = element.widget;
    final kind = switch (widget) {
      // An icon is a letter of the icon font.
      RichText(:final text) when !_isIcon(text) => _Kind.text,
      LinearProgressIndicator() || InputDecorator() => _Kind.box,
      DecoratedBox(decoration: BoxDecoration(:final color, :final border))
          when color != null || border != null =>
        _Kind.box,
      TextButton() => null,
      ButtonStyleButton() || SegmentedButton() => _Kind.button,
      RawChip() => _Kind.chip,
      _ => null,
    };
    if (kind != null) {
      // A chip draws less than the area it can be tapped in, too.
      final drawn = kind == _Kind.chip
          ? find
                .descendant(
                  of: find.byWidget(widget),
                  matching: find.byType(Material),
                )
                .evaluate()
                .first
          : element;
      final box = drawn.renderObject! as RenderBox;
      final text = widget is RichText
          ? widget.text.toPlainText()
          : '${widget.runtimeType}';
      parent = _Item(
        kind,
        text.substring(0, math.min(30, text.length)),
        box.localToGlobal(Offset.zero) & box.size,
        parent,
      );
      items.add(parent);
    }
    element.visitChildren((child) => visit(child, parent));
  }

  // A dialog covers what is under it, and so does a sheet.
  visit(
    [
      for (final view in [Dialog, BottomSheet, Scaffold])
        ...find.byType(view).evaluate(),
    ].first,
    null,
  );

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
              when below.rect.top - above.rect.bottom < room)
            '${(below.rect.top - above.rect.bottom).toStringAsFixed(1)} dp '
                'from "${above.name}" to "${below.name}"',
  ];
}

/// Cards next to each other that do not start and end together.
List<String> _uneven(WidgetTester tester) {
  final cards = [
    for (final card in find.byType(EntryCard).evaluate())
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
    for (final paragraph in _paragraphs(tester))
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

bool _isIcon(InlineSpan text) =>
    text.style?.fontFamily?.contains('MaterialIcons') ?? false;
