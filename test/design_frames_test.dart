import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/app/widgets/feedback_states.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import 'support/design_checks.dart';
import 'support/design_frames.dart';
import 'support/feature_test_harness.dart';

/// The screens of the design up to S12, and rules for single screens.
void main() {
  setUpAll(loadAppFonts);

  checkDesign(designFrames.take(13));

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

    testWidgets('the Urdu emergency steps', (tester) async {
      await show(tester, 'S08');
      final step = tester.renderObject<RenderParagraph>(
        find.textContaining('تھانہ پوچھیں'),
      );
      expect(step.textDirection, TextDirection.rtl);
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
            .ancestor(
              of: find.text(label),
              matching: find.descendant(
                of: find.byType(EntryLanguagePill),
                matching: find.byType(DecoratedBox),
              ),
            )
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
