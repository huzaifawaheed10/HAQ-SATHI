import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/design_frames.dart';

/// Details of the design that no other test looks at.
void main() {
  setUpAll(loadAppFonts);

  Future<void> show(
    WidgetTester tester,
    String number, {
    bool dark = false,
  }) async {
    // The screen before it, with its data, is gone.
    await tester.pumpWidget(const SizedBox());
    await designFrames
        .firstWhere((frame) => frame.name.startsWith(number))
        .pump(tester, locale: const Locale('en'), dark: dark);
    // The whole page, so that every part of it is built.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 3000);
    addTearDown(tester.view.reset);
    await tester.pump();
  }

  /// The style of [words] with everything that it takes from around it.
  TextStyle styleOf(WidgetTester tester, String words) => tester
      .widget<RichText>(
        find.descendant(
          of: find.text(words).first,
          matching: find.byType(RichText),
        ),
      )
      .text
      .style!;

  HaqPalette palette(WidgetTester tester) =>
      HaqPalette.of(tester.element(find.byType(EntryPage).first));

  Finder cardOf(String text) =>
      find.ancestor(of: find.text(text), matching: find.byType(EntryCard));

  /// The space between the last row in the card of [text] and its edge.
  double under(WidgetTester tester, String text, Finder last) =>
      tester.getBottomLeft(cardOf(text)).dy -
      tester
          .getBottomLeft(find.descendant(of: cardOf(text), matching: last).last)
          .dy;

  testWidgets('S03: the switches use the space of their card', (tester) async {
    await show(tester, 'S03');

    const name = 'Adv. Synthetic Mahmood Khan';
    expect(under(tester, name, find.byType(HaqSwitchRow)), lessThan(6));
    // The areas and the city stand right under the name.
    expect(
      tester.getTopLeft(find.text('Criminal law · Family law · Peshawar')).dy -
          tester.getBottomLeft(find.text(name)).dy,
      lessThan(4),
    );
  });

  testWidgets('S16: the last row uses the space of its card', (tester) async {
    await show(tester, 'S16');
    expect(under(tester, 'Dark mode', find.byType(InkWell)), lessThan(6));
  });

  testWidgets('S06: a court is dark text on the colour of the page', (
    tester,
  ) async {
    await show(tester, 'S06');

    final court = find.text(isolated('Peshawar High Court'));
    final p = palette(tester);
    final chip = tester.widget<Container>(
      find.ancestor(of: court, matching: find.byType(Container)).first,
    );
    expect((chip.decoration! as BoxDecoration).color, p.bg);
    final style = tester.widget<Text>(court).style!;
    expect(style.color, p.ink);
    expect(style.fontWeight, FontWeight.w500);
  });

  testWidgets('the page has its own colour under cards and fields', (
    tester,
  ) async {
    for (final (dark, page) in [
      (false, const Color(0xFFF7F9F8)),
      (true, const Color(0xFF0F1915)),
    ]) {
      await show(tester, 'S16', dark: dark);
      final context = tester.element(find.byType(EntryPage));
      expect(Theme.of(context).scaffoldBackgroundColor, page);
    }
  });

  testWidgets('an outlined button shows what is under it', (tester) async {
    await show(tester, 'S16');
    final button = find.ancestor(
      of: find.text('Delete my history'),
      matching: find.byType(OutlinedButton),
    );
    final fill = find.descendant(of: button, matching: find.byType(Material));
    expect(tester.widget<Material>(fill.first).color, Colors.transparent);
  });

  testWidgets('S16: deleting is red', (tester) async {
    await show(tester, 'S16');
    expect(styleOf(tester, 'Delete my history').color, const Color(0xFFDC2626));
  });

  testWidgets('the points of a list are green and at its edge', (tester) async {
    await show(tester, 'S08');
    final style = styleOf(tester, '•');
    expect(style.color, palette(tester).green);
    expect(style.fontWeight, FontWeight.w700);
    expect(
      tester.getTopLeft(find.text('•').first).dx,
      tester.getTopLeft(find.text('Immediate Steps (Stay Calm)')).dx,
    );
  });

  // The design has two kinds of titles on its cards.
  for (final (screen, titles) in [
    ('S04', ['Quick Case Update']),
    ('S05', ['Money by month', 'Cases by practice area']),
    ('S06', ['Courts & Practice Areas', 'Chamber & Office Hours']),
    (
      'S11',
      ['Verified lawyers by city', 'Most searched articles (counts only)'],
    ),
    ('S13', ['Recent Admin Activity Log']),
  ]) {
    testWidgets('$screen: titles in the font of the text', (tester) async {
      await show(tester, screen);
      for (final title in titles) {
        final style = styleOf(tester, title);
        expect(style.fontFamily, 'Inter', reason: title);
        expect(style.fontWeight, FontWeight.w700, reason: title);
      }
    });
  }

  // On these screens the most important button stands out.
  for (final (screen, label) in [
    ('S02', 'I Understand & Enter'),
    ('S08', 'Open Pre-Filled SMS + GPS Pin'),
    ('S12', 'Approve & Publish Profile'),
  ]) {
    testWidgets('$screen: the large button in the font of the titles', (
      tester,
    ) async {
      await show(tester, screen);
      expect(styleOf(tester, label).fontFamily, 'PlusJakartaSans');
    });
  }

  testWidgets('numbers are larger where they are the news of the page', (
    tester,
  ) async {
    double sizeIn(String label) {
      final tile = find.byWidgetPredicate(
        (w) => w is HaqMetric && w.label == label,
      );
      return styleOf(
        tester,
        tester.widget<HaqMetric>(tile.first).value,
      ).fontSize!;
    }

    await show(tester, 'S11');
    expect(sizeIn('Verified lawyers'), 17);
    await show(tester, 'S05');
    expect(sizeIn('Money received'), 15);
    await show(tester, 'S03');
    expect(sizeIn('New'), 14);
  });

  testWidgets('the title of an empty page is a little larger', (tester) async {
    for (final (screen, title) in [
      ('S21', 'No requests yet'),
      ('S24', 'Location is off'),
    ]) {
      await show(tester, screen);
      final style = styleOf(tester, title);
      expect(style.fontSize, 15, reason: title);
      expect(style.fontWeight, FontWeight.w800, reason: title);
    }
  });

  testWidgets('S11: the pages that are not open are quiet', (tester) async {
    await show(tester, 'S11');
    expect(styleOf(tester, 'Overview').fontWeight, FontWeight.w700);
    for (final other in ['Lawyers', 'Reports', 'Content']) {
      final style = styleOf(tester, other);
      expect(style.color, palette(tester).mute, reason: other);
      expect(style.fontWeight, FontWeight.w400, reason: other);
    }
    await show(tester, 'S05');
    expect(styleOf(tester, 'Month').color, palette(tester).mute);
    expect(styleOf(tester, 'Month').fontWeight, FontWeight.w400);
  });

  testWidgets('S11: the colours of names and numbers', (tester) async {
    await show(tester, 'S11');
    final p = palette(tester);
    TextStyle number(String name) => tester
        .widget<RichText>(
          find
              .descendant(
                of: find.ancestor(
                  of: find.textContaining(name),
                  matching: find.byType(HaqFact),
                ),
                matching: find.byType(RichText),
              )
              .last,
        )
        .text
        .style!;

    // A city: its name is dark, its number quiet.
    expect(styleOf(tester, 'Peshawar').color, p.ink);
    expect(number('Peshawar').color, p.mute);
    expect(number('Peshawar').fontWeight, FontWeight.w400);
    // An article: its number is green.
    expect(number('Article 10').color, p.green);
    expect(number('Article 10').fontWeight, FontWeight.w700);
    // A status: the other way round.
    expect(styleOf(tester, 'Sent').color, p.mute);
    expect(number('Sent').color, p.ink);
  });

  testWidgets('S13: a closed report is a name and what became of it', (
    tester,
  ) async {
    await show(tester, 'S13');
    final p = palette(tester);
    expect(styleOf(tester, 'Adv. Synthetic Yousafzai').color, p.mute);
    expect(styleOf(tester, 'Dismissed').color, p.ink);
    expect(styleOf(tester, 'Dismissed').fontWeight, FontWeight.w600);
    expect(find.text('Rude behaviour'), findsNothing);
    // What the administrators did is quiet as well.
    final done = find.textContaining('Approved a lawyer application');
    expect(
      styleOf(tester, tester.widget<Text>(done).textSpan!.toPlainText()).color,
      p.mute,
    );
  });

  testWidgets('S12: rejecting has a light red line', (tester) async {
    await show(tester, 'S12');
    final button = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Reject with Reason'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(button.style!.side!.resolve({})!.color, palette(tester).redLine);
  });

  testWidgets('S01: the language that is not chosen is quiet', (tester) async {
    await show(tester, 'S01');
    expect(styleOf(tester, 'EN').fontWeight, FontWeight.w700);
    expect(styleOf(tester, 'اردو').fontWeight, FontWeight.w400);
    // The letter of Google is not in the font of the titles.
    expect(styleOf(tester, 'G').fontFamily, 'Inter');
  });

  testWidgets('S05: the months are dark', (tester) async {
    await show(tester, 'S05');
    expect(styleOf(tester, 'Dec').color, palette(tester).ink);
  });

  testWidgets('S09: the fee stands in the middle of the name and the place', (
    tester,
  ) async {
    await show(tester, 'S09');
    final name = tester.getTopLeft(find.text('Adv. Synthetic Yousafzai')).dy;
    final place = tester
        .getBottomLeft(find.textContaining('Family · Peshawar').first)
        .dy;
    final fee = tester.getCenter(
      find.widgetWithText(HaqChip, 'Free consultation').first,
    );
    expect(fee.dy, closeTo((name + place) / 2, 1));
  });

  testWidgets('S13: who reviewed an article is quiet, without empty space', (
    tester,
  ) async {
    await show(tester, 'S13');
    final by = find.textContaining('reviewed by');
    final style = styleOf(tester, tester.widget<Text>(by.first).data!);
    expect(style.color, palette(tester).mute);
    expect(
      under(tester, 'Article Summary Audit', find.byType(TextButton)),
      lessThan(6),
    );
  });

  testWidgets('S11: the bar at the bottom', (tester) async {
    await show(tester, 'S11');
    const words = 'Verification & Governance';
    expect(styleOf(tester, words).fontSize, 12);
    final pill = find.ancestor(
      of: find.text(words),
      matching: find.byType(Container),
    );
    // The design has 20 dp at both ends.
    expect(
      tester.getSize(pill.first).width - tester.getSize(find.text(words)).width,
      40,
    );
  });

  testWidgets('corners that are not like the others', (tester) async {
    double corner(Finder part) => switch (tester.widget(part)) {
      final Container box =>
        (box.decoration! as BoxDecoration).borderRadius!
            .resolve(TextDirection.ltr)
            .topLeft
            .x,
      final Material button =>
        (button.shape! as RoundedRectangleBorder).borderRadius
            .resolve(TextDirection.ltr)
            .topLeft
            .x,
      _ => throw StateError('no corners'),
    };
    Finder around(String words, Type part) =>
        find.ancestor(of: find.text(words), matching: find.byType(part)).first;

    await show(tester, 'S02');
    expect(corner(around('I Understand & Enter', Material)), 16);
    await show(tester, 'S06');
    expect(corner(around('Experience', Container)), 12);
    await show(tester, 'S03');
    expect(corner(around('Accepted', Container)), 16);
    await show(tester, 'S08');
    expect(corner(around('Call 1099', Material)), 8);
  });

  testWidgets('S20: the circles stand at the edge of the page', (tester) async {
    await show(tester, 'S20');
    final circle = find.descendant(
      of: find.byType(RadioListTile<int>).first,
      matching: find.byType(Radio<int>),
    );
    // 18 dp of them are drawn, in the middle of this.
    expect(tester.getTopLeft(circle).dx, 16);
    expect(tester.getSize(circle).width, 24);
    expect(tester.getTopLeft(find.text('Rude or unprofessional')).dx, 48);
  });

  testWidgets('S21: what it says under the title is small', (tester) async {
    await show(tester, 'S21');
    final body = find.textContaining('When a citizen sends you a request');
    final style = styleOf(tester, tester.widget<Text>(body).data!);
    expect(style.fontSize, lessThan(12));
    expect(style.color, palette(tester).mute);
  });

  testWidgets('S22: a button that waits for the internet is grey', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      await show(tester, 'S22', dark: dark);
      final p = palette(tester);
      final button = find.widgetWithText(
        FilledButton,
        'Find a lawyer (needs internet)',
      );
      expect(tester.widget<FilledButton>(button).enabled, isFalse);
      final fill = find.descendant(of: button, matching: find.byType(Material));
      expect(
        tester.widget<Material>(fill.first).color,
        dark ? p.line : p.line.withValues(alpha: .6),
      );
    }
  });
}
