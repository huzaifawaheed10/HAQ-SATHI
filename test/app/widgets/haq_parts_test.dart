import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/core/theme/haq_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_fonts.dart';
import '../../support/pixels.dart';

/// The parts that the pages of the design share.
void main() {
  setUpAll(loadAppFonts);

  late HaqPalette palette;

  /// Shows [child] in the middle of a sheet, or in the field of a page.
  Future<void> show(
    WidgetTester tester,
    Widget child, {
    bool dark = false,
    FieldTone? field,
    bool still = false,
    double scale = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 700);
    addTearDown(tester.view.reset);
    final page = Builder(
      builder: (context) {
        palette = HaqPalette.of(context);
        return Center(child: child);
      },
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('all'),
        child: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 700),
            disableAnimations: still,
            textScaler: TextScaler.linear(scale),
          ),
          child: MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            home: Scaffold(
              body: field == null ? page : OnField(tone: field, child: page),
            ),
          ),
        ),
      ),
    );
    // What was there before goes over into it.
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<Pixels> look(WidgetTester tester) =>
      Pixels.of(tester, find.byKey(const Key('all')));

  /// The colour of [part] near its upper left corner, inside its line.
  Future<Color> fillOf(WidgetTester tester, Finder part) async {
    final box = tester.getRect(part);
    return (await look(tester)).at(box.centerLeft + const Offset(4, 0));
  }

  Color inkOf(WidgetTester tester, String words) => tester
      .widget<RichText>(
        find.descendant(of: find.text(words), matching: find.byType(RichText)),
      )
      .text
      .style!
      .color!;

  group('a label', () {
    testWidgets('is flat, 28 high, and mint, gold or red', (tester) async {
      for (final dark in [false, true]) {
        for (final tone in HaqTone.values) {
          await show(tester, HaqChip('Verified', tone: tone), dark: dark);
          final (fill, ink) = switch (tone) {
            HaqTone.mint => (palette.pill, palette.green),
            HaqTone.gold => (palette.goldBack, palette.goldInk),
            HaqTone.red => (palette.redBack, palette.redInk),
            HaqTone.plain => (palette.track, palette.mute),
          };
          final chip = find.byType(HaqChip);
          expect(tester.getSize(chip).height, 28, reason: '$tone');
          expect(await fillOf(tester, chip), looksLike(fill), reason: '$tone');
          expect(inkOf(tester, 'Verified'), ink, reason: '$tone');
        }
      }
    });

    testWidgets('is white and see-through in the green field', (tester) async {
      await show(
        tester,
        const ColoredBox(
          color: Color(0xFF134E3A),
          child: Padding(
            padding: EdgeInsets.all(20),
            child: HaqChip('Verified'),
          ),
        ),
        field: FieldTone.green,
      );
      final chip = find.byType(HaqChip);
      expect(tester.getSize(chip).height, 32);
      expect(inkOf(tester, 'Verified'), Colors.white);
      expect(
        await fillOf(tester, chip),
        looksLike(
          Color.alphaBlend(const Color(0x2BFFFFFF), const Color(0xFF134E3A)),
        ),
      );
    });
  });

  group('one of several answers', () {
    testWidgets('is a key, and pushed in when it is chosen', (tester) async {
      final semantics = tester.ensureSemantics();
      final taps = <bool>[];
      for (final chosen in [false, true]) {
        await show(
          tester,
          HaqChoice(label: '10 km', selected: chosen, onSelected: taps.add),
        );
        final key = find.byType(HaqChoice);
        final box = tester.getRect(
          find.descendant(of: key, matching: find.byType(Material)),
        );
        expect(box.height, 42);
        final seen = await look(tester);
        final edge = box.bottomCenter + const Offset(0, 2);
        if (chosen) {
          // The face stands 3 dp lower than the others, without an edge.
          expect(
            seen.at(box.bottomCenter + const Offset(20, 1)),
            looksLike(palette.chosen, by: 12),
          );
          expect(
            seen.at(box.topCenter + const Offset(20, 1)),
            isNot(looksLike(palette.chosen, by: 12)),
          );
          expect(inkOf(tester, '10 km'), Colors.white);
        } else {
          expect(seen.at(edge), looksLike(palette.keyEdge));
          expect(inkOf(tester, '10 km'), palette.keyInk);
        }
        expect(
          tester.getSemantics(key),
          matchesSemantics(
            label: '10 km',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasSelectedState: true,
            isSelected: chosen,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        await tester.tap(key);
      }
      expect(taps, [true, false]);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('has a thin line of gold in the field', (tester) async {
      await show(
        tester,
        HaqChoice(label: 'Near me', selected: true, onSelected: (_) {}),
        field: FieldTone.green,
      );
      final box = tester.getRect(
        find.descendant(
          of: find.byType(HaqChoice),
          matching: find.byType(Material),
        ),
      );
      expect(
        (await look(tester)).at(box.centerLeft + const Offset(1, 3)),
        looksLike(const Color(0xFFD9B25C), by: 24),
      );
    });

    testWidgets('that cannot be chosen is flat', (tester) async {
      await show(
        tester,
        const HaqChoice(label: 'Rating', selected: false, onSelected: null),
      );
      expect(inkOf(tester, 'Rating'), palette.mute);
    });
  });

  group('a switch', () {
    testWidgets('is 58 by 34, and the whole row can be tapped', (tester) async {
      final semantics = tester.ensureSemantics();
      bool? changed;
      await show(
        tester,
        HaqSwitchRow(
          label: 'Available for new requests',
          value: false,
          onChanged: (value) => changed = value,
        ),
      );

      expect(tester.getSize(find.byType(HaqSwitch)), const Size(58, 34));
      expect(
        tester.getSize(find.byType(HaqSwitchRow)).height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(find.text('Available for new requests'));
      expect(changed, isTrue);
      expect(
        tester.getSemantics(find.byType(HaqSwitchRow)),
        matchesSemantics(
          label: 'Available for new requests',
          hasToggledState: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('has a brass ball at its end when it is on', (tester) async {
      for (final dark in [false, true]) {
        for (final value in [false, true]) {
          await show(
            tester,
            HaqSwitchRow(label: 'Dark mode', value: value, onChanged: (_) {}),
            dark: dark,
          );
          final box = tester.getRect(find.byType(HaqSwitch));
          final seen = await look(tester);
          final left = seen.at(box.topLeft + const Offset(17, 17));
          final right = seen.at(box.topLeft + const Offset(41, 17));
          if (value) {
            expect(left, looksLike(palette.chosen, by: 12));
            expect(right.b, lessThan(right.r - .15), reason: 'brass');
          } else {
            expect(left, looksLike(const Color(0xFFEBF0ED), by: 24));
            expect(right, looksLike(palette.switchOff, by: 12));
          }
        }
      }
    });

    testWidgets('moves its ball, or not at all without animations', (
      tester,
    ) async {
      for (final still in [false, true]) {
        var on = false;
        late StateSetter set;
        await show(
          tester,
          StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return HaqSwitchRow(
                label: 'Dark mode',
                value: on,
                onChanged: (_) {},
              );
            },
          ),
          still: still,
        );
        set(() => on = true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        final box = tester.getRect(find.byType(HaqSwitch));
        final end = (await look(tester)).at(box.topLeft + const Offset(50, 17));
        // Half way the ball has not reached the end yet.
        expect(end.b < end.r - .15, still);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('that cannot be used does not react', (tester) async {
      await show(
        tester,
        const HaqSwitchRow(label: 'Off', value: false, onChanged: null),
      );
      await tester.tap(find.text('Off'));
      expect(tester.widget<HaqSwitch>(find.byType(HaqSwitch)).enabled, isFalse);
    });
  });

  group('a check box', () {
    testWidgets('is 28 by 28 and has a gold tick', (tester) async {
      final semantics = tester.ensureSemantics();
      final changes = <bool>[];
      for (final value in [false, true]) {
        await show(
          tester,
          HaqCheckRow(
            label: 'Under 1 year',
            value: value,
            onChanged: changes.add,
          ),
        );
        final box = tester.getRect(find.byType(HaqCheck));
        expect(box.size, const Size(28, 28));
        expect(
          (await look(tester)).at(box.bottomLeft + const Offset(8, -5)),
          looksLike(value ? palette.chosen : palette.well, by: 12),
        );
        expect(
          tester.getSemantics(find.byType(HaqCheckRow)),
          matchesSemantics(
            label: 'Under 1 year',
            hasCheckedState: true,
            isChecked: value,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        await tester.tap(find.text('Under 1 year'));
      }
      expect(changes, [true, false]);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('is round where only one can be chosen', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(
        tester,
        HaqCheckRow(
          label: 'Fee dispute',
          value: true,
          round: true,
          onChanged: (_) {},
        ),
      );
      final box = tester.getRect(find.byType(HaqCheck));
      expect(
        (await look(tester)).at(box.topLeft + const Offset(3, 3)),
        looksLike(palette.sheet),
      );
      expect(
        tester
            .getSemantics(find.byType(HaqCheckRow))
            .flagsCollection
            .isInMutuallyExclusiveGroup,
        isTrue,
      );
      semantics.dispose();
    });
  });

  testWidgets('a field has its label above it, also for a screen reader', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(
      tester,
      const LabeledField(label: 'Case title', child: TextField()),
    );

    expect(
      tester.getRect(find.byType(TextField)).top -
          tester.getRect(find.text('Case title')).bottom,
      6,
    );
    expect(tester.getSemantics(find.byType(EditableText)).label, 'Case title');
    semantics.dispose();
  });

  testWidgets('a screen reader reads a field apart from the words around it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(
      tester,
      // A part of a page is one piece where nothing in it is separate.
      ListView(
        children: const [
          Column(
            children: [
              Text('Verified lawyers'),
              LabeledField(label: 'Search name', child: TextField()),
              Text('Synthetic Afridi'),
            ],
          ),
        ],
      ),
    );

    expect(tester.getSemantics(find.byType(EditableText)).label, 'Search name');
    semantics.dispose();
  });

  testWidgets('a note is a coin and green words, without a box', (
    tester,
  ) async {
    await show(tester, const HaqNote('Your data is safe.'));
    expect(inkOf(tester, 'Your data is safe.'), palette.green);
    final coin = tester.getRect(find.byType(HaqCoin));
    expect(coin.size, const Size(24, 24));
    final seen = await look(tester);
    final brass = seen.at(coin.topLeft + const Offset(6, 12));
    expect(brass.b, lessThan(brass.r - .15));
    expect(
      seen.at(
        tester.getRect(find.byType(HaqNote)).topRight + const Offset(-2, 2),
      ),
      looksLike(palette.sheet),
    );
  });

  testWidgets('the points of a list are brass', (tester) async {
    await show(tester, const HaqBullets(['First', '*Second* thing']));
    final first = tester.getRect(find.text('First', findRichText: true));
    final second = tester.getRect(
      find.text('Second thing', findRichText: true),
    );
    expect(second.top - first.bottom, 9);
    final point = (await look(tester))
        .at(first.topLeft + const Offset(-15, 12));
    expect(point.b, lessThan(point.r - .15));
  });

  testWidgets('numbers side by side are flat, with thin lines between them', (
    tester,
  ) async {
    await show(
      tester,
      const HaqNumbers([
        HaqMetric(value: '18', label: 'Verified lawyers'),
        HaqMetric(value: '1', label: 'Open report'),
      ]),
    );
    final row = tester.getRect(find.byType(HaqNumbers));
    final seen = await look(tester);
    // It lies between two dots of this small picture.
    expect(seen.at(row.center), looksLike(palette.line, by: 20));
    expect(
      seen.at(row.center + const Offset(4, 0)),
      looksLike(palette.sheet, by: 1),
    );
    expect(seen.at(row.topLeft + const Offset(1, 1)), looksLike(palette.sheet));
    final number = tester.widget<Text>(find.text('18')).style!;
    expect(number.fontSize, 21);
    expect(number.fontWeight, FontWeight.w800);
  });

  testWidgets('rows that are only read have a thin line between them', (
    tester,
  ) async {
    await show(
      tester,
      const HaqRows([
        HaqFact('12 Dec, 10:00', 'State vs Khan'),
        HaqFact('15 Dec, 09:30', 'Ali vs Noor'),
      ]),
    );
    final first = tester.getRect(find.byType(HaqFact).first);
    expect(first.height, 42);
    final seen = await look(tester);
    expect(
      seen.at(first.bottomLeft + const Offset(2, -1)),
      looksLike(palette.line),
    );
    expect(
      seen.at(
        tester.getRect(find.byType(HaqFact).last).bottomLeft +
            const Offset(2, -1),
      ),
      looksLike(palette.sheet),
    );
  });

  testWidgets('a bar shows how much is done', (tester) async {
    await show(
      tester,
      const HaqBar(label: 'Criminal', value: '8 cases', part: .75),
    );
    final bar = tester.getRect(find.byKey(HaqBar.track));
    expect(bar.height, 13);
    final seen = await look(tester);
    final full = seen.at(bar.centerLeft + Offset(bar.width * .7, 4));
    final empty = seen.at(bar.centerLeft + Offset(bar.width * .8, 4));
    expect(full, looksLike(const Color(0xFF14523E), by: 16));
    expect(empty, looksLike(palette.track, by: 12));
  });

  testWidgets('a name plate grows with its name', (tester) async {
    for (final scale in [1.0, 2.0]) {
      await show(
        tester,
        const HaqPlate(
          name: 'Adv. Synthetic Mahmood Khan Yousafzai',
          line: 'KPK-BAR-0000',
        ),
        scale: scale,
      );
      expect(tester.takeException(), isNull);
      final plate = tester.getRect(find.byType(HaqPlate));
      expect(plate.height, greaterThanOrEqualTo(84));
      // The frame is 11 dp high.
      final name = tester.getRect(
        find.text('Adv. Synthetic Mahmood Khan Yousafzai'),
      );
      expect(name.top - plate.top, greaterThanOrEqualTo(11));
      expect(
        plate.bottom - tester.getRect(find.text('KPK-BAR-0000')).bottom,
        greaterThanOrEqualTo(11),
      );
    }
    expect(
      inkOf(tester, 'Adv. Synthetic Mahmood Khan Yousafzai'),
      const Color(0xFFFFE9B8),
    );
  });

  testWidgets('three dots are light in the green field', (tester) async {
    for (final (field, dark) in [
      (FieldTone.green, false),
      (FieldTone.mint, false),
      (null, false),
    ]) {
      await show(
        tester,
        HaqMenu([HaqMenuItem(HaqIcons.block, 'Block', () {})]),
        field: field,
        dark: dark,
      );
      expect(
        tester.widget<Icon>(find.byIcon(HaqIcons.dots)).color,
        switch (field) {
          FieldTone.green => Colors.white,
          FieldTone.mint => palette.ink,
          _ => palette.mute,
        },
      );
    }
  });

  testWidgets('the keyboard reaches a switch', (tester) async {
    bool? changed;
    await show(
      tester,
      HaqSwitchRow(label: 'On', value: false, onChanged: (v) => changed = v),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(changed, isTrue);
  });
}
