import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/core/theme/haq_icons.dart';
import 'package:haqsathi/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_fonts.dart';
import '../../support/pixels.dart';

/// The frame of every page: a coloured field with the title, a sheet of paper
/// with round corners over its lower edge, and one object that stands there.
void main() {
  setUpAll(loadAppFonts);

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    String language = 'en',
    bool dark = false,
    double scale = 1,
    double width = 390,
    double statusBar = 0,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 700)
      ..padding = FakeViewPadding(top: statusBar);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        child: RepaintBoundary(
          key: const Key('all'),
          child: MaterialApp(
            theme: dark ? AppTheme.dark : AppTheme.light,
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: page,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<Pixels> look(WidgetTester tester) =>
      Pixels.of(tester, find.byKey(const Key('all')));

  // The numbers of 04 My Cases in the design.
  const cases = PageHead(
    sheetAt: 183,
    big: 'Today, 2:00 PM',
    small: 'State vs Khan',
    object: HeadObject('case_file', size: 153, top: 62.2, end: 4),
  );

  testWidgets('the title and the chip share one row in the field', (
    tester,
  ) async {
    await show(
      tester,
      const EntryPage(
        title: 'Settings',
        chip: HaqChip('Verified'),
        children: [Text('Content')],
      ),
    );

    final title = tester.getRect(find.text('Settings'));
    final chip = tester.getRect(find.byType(HaqChip));
    expect(title.left, 20);
    // 16 below the status bar, in a row of 40.
    expect(title.center.dy, closeTo(36, 1));
    expect(chip.right, 370);
    expect(chip.height, 32);
    expect(chip.center.dy, closeTo(36, 1));
    // The sheet starts at 96, its first part 26 below that.
    expect(tester.getTopLeft(find.text('Content')), const Offset(20, 122));
    expect(find.byType(EntryLanguagePill), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('the sheet lies on the field, ${dark ? 'dark' : 'light'}', (
      tester,
    ) async {
      for (final (tone, edge) in [
        (FieldTone.green, dark ? 0xFF0A3024 : 0xFF0F4333),
        (FieldTone.red, dark ? 0xFF651410 : 0xFF8A1912),
        (FieldTone.mint, dark ? 0xFF1D3128 : 0xFFE3EFE9),
        (FieldTone.pill, dark ? 0xFF233B30 : 0xFFE3EFE9),
      ]) {
        await show(
          tester,
          EntryPage(
            title: 'T',
            head: PageHead(tone: tone),
            children: const [],
          ),
          dark: dark,
        );
        final seen = await look(tester);
        final palette = HaqPalette.forBrightness(
          dark ? Brightness.dark : Brightness.light,
        );
        // Its corners are round: the field shows beside them. Peshawar stands
        // in a green one.
        for (final at in const [Offset(2, 60), Offset(1, 98)]) {
          expect(
            seen.at(at),
            tone == FieldTone.green
                ? isNot(looksLike(palette.sheet, by: 20))
                : looksLike(Color(edge)),
          );
        }
        expect(
          seen.at(const Offset(388, 98)),
          isNot(looksLike(palette.sheet, by: 2)),
        );
        expect(seen.at(const Offset(195, 98)), looksLike(palette.sheet));
        expect(seen.at(const Offset(1, 130)), looksLike(palette.sheet));
      }
    });
  }

  testWidgets('the object stands on the edge of the sheet', (tester) async {
    await show(
      tester,
      const EntryPage(
        title: 'My Cases',
        head: cases,
        long: true,
        children: [Text('Content')],
      ),
    );
    final object = tester.getRect(find.byType(HaqPicture));
    expect(object.size, const Size(153, 153));
    expect(object.right, 386);
    expect(object.top, closeTo(62.2, .1));
    // Long pages are closer together.
    expect(tester.getTopLeft(find.text('Content')), const Offset(20, 203));
    final big = tester.getRect(find.text('Today, 2:00 PM'));
    expect(big.topLeft, const Offset(20, 72));
    expect(big.right, lessThanOrEqualTo(object.left + 4));
    expect(tester.getTopLeft(find.text('State vs Khan')).dx, 20);
  });

  testWidgets('in Urdu the object stands on the left', (tester) async {
    await show(
      tester,
      const EntryPage(title: 'مقدمات', head: cases, children: []),
      language: 'ur',
    );
    expect(tester.getTopLeft(find.byType(HaqPicture)).dx, 4);
    expect(tester.getTopRight(find.text('مقدمات')).dx, 370);
    // The pictures themselves are not turned around.
    final pictures = tester.widgetList<Image>(find.byType(Image));
    expect(pictures.map((it) => it.matchTextDirection), [false, false]);
  });

  testWidgets('large text and small phones keep the text readable', (
    tester,
  ) async {
    for (final (width, scale) in [
      (390.0, 1.3),
      (320.0, 1.0),
      (320.0, 1.3),
      (360.0, 1.5),
    ]) {
      await show(
        tester,
        const EntryPage(title: 'My Cases', head: cases, children: []),
        width: width,
        scale: scale,
      );
      expect(tester.takeException(), isNull);
      final object = tester.getRect(find.byType(HaqPicture));
      expect(object.width, lessThan(153));
      final room = tester
          .renderObject<RenderBox>(find.text('Today, 2:00 PM'))
          .constraints
          .maxWidth;
      expect(
        room,
        greaterThanOrEqualTo((width - 40) * .55 - .1),
        reason: '$width dp, text $scale',
      );
      // It still stands on the edge of the sheet.
      final edge = object.top + object.height * .9;
      final field = tester.getRect(find.byType(PageField));
      expect(edge - (field.bottom - 26), inInclusiveRange(8, 18));
    }

    await show(
      tester,
      const EntryPage(title: 'My Cases', head: cases, children: []),
      scale: 1.6,
    );
    expect(find.byType(HaqPicture), findsNothing);
  });

  testWidgets('with large text the chip stands under the title', (
    tester,
  ) async {
    await show(
      tester,
      const EntryPage(
        title: 'My Cases & History',
        chip: HaqChip('A Synthetic Citizen Name'),
        children: [],
      ),
      width: 320,
      scale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.byType(HaqChip)).dy,
      greaterThan(tester.getBottomLeft(find.text('My Cases & History')).dy),
    );
  });

  testWidgets('a long title gets smaller before it needs a second line', (
    tester,
  ) async {
    await show(
      tester,
      const EntryPage(
        title: 'Reports & Content',
        chip: HaqChip('12 Open reports'),
        children: [],
      ),
    );
    final text = tester.widget<Text>(find.text('Reports & Content'));
    expect(text.style!.fontSize, inInclusiveRange(20, 25.5));
    expect(tester.getSize(find.text('Reports & Content')).height, lessThan(36));
  });

  testWidgets('the field scrolls away, but not behind the clock', (
    tester,
  ) async {
    await show(
      tester,
      EntryPage(
        title: 'Settings',
        children: [for (var i = 0; i < 60; i++) Text('Line $i')],
      ),
      statusBar: 30,
    );
    expect(tester.getTopLeft(find.text('Line 0')).dy, 152);
    final field = (await look(tester)).at(const Offset(4, 10));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pump();
    expect(find.text('Settings').hitTestable(), findsNothing);
    final seen = await look(tester);
    expect(seen.at(const Offset(4, 10)), looksLike(field));
    expect(seen.at(const Offset(4, 10)), looksLike(const Color(0xFF0F4333)));
    expect(seen.at(const Offset(380, 40)), looksLike(Colors.white));
  });

  testWidgets('what is typed on a page stays when it scrolls out of sight', (
    tester,
  ) async {
    await show(
      tester,
      EntryPage(
        title: 'Settings',
        children: [
          const _Reason(),
          for (var i = 0; i < 60; i++) Text('Line $i'),
        ],
      ),
    );
    await tester.enterText(find.byType(TextField), 'Half written');
    // Without the keyboard nothing holds the field any more.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 500));
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    for (final jump in [false, true]) {
      if (jump) {
        // Farther than the page is long, as its length is only guessed at
        // first.
        position.jumpTo(position.maxScrollExtent * 3);
      } else {
        await tester.fling(
          find.byType(CustomScrollView),
          const Offset(0, -600),
          9000,
        );
      }
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text('Half written'), findsOneWidget);
    }
  });

  for (final language in ['en', 'ur']) {
    testWidgets('an open menu stays in sight when the phone is turned, '
        '$language', (tester) async {
      var chosen = 0;
      await show(
        tester,
        language: language,
        EntryPage(
          title: 'Settings',
          children: [
            const SizedBox(height: 500),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: HaqMenu([
                HaqMenuItem(HaqIcons.block, 'Block', () => chosen++),
              ]),
            ),
            const SizedBox(height: 900),
          ],
        ),
      );
      await tester.tap(find.byType(HaqMenu));
      await tester.pumpAndSettle();
      // The part of the page with the menu is out of sight then, and has no
      // place on the screen.
      const turned = Size(700, 200);
      tester.view.physicalSize = turned;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(HaqMenu), findsNothing);
      final entry = tester.getRect(find.text('Block'));
      expect((Offset.zero & turned).expandToInclude(entry).size, turned);

      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      expect(chosen, 1);
      expect(find.text('Block'), findsNothing);
    });
  }

  testWidgets('the app name and the languages, where the design has them', (
    tester,
  ) async {
    await show(
      tester,
      const EntryPage(
        title: 'HaqSathi',
        wordmark: true,
        languagePill: true,
        children: [],
      ),
    );

    expect(find.byType(EntryBrandWordmark), findsOneWidget);
    expect(find.text('HaqSathi', findRichText: true), findsOneWidget);
    expect(find.byType(EntryLanguagePill), findsOneWidget);
    // The pill ends at the margin of the page and can be tapped in 48 dp.
    expect(tester.getTopRight(find.byType(EntryLanguagePill)).dx, 370);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  testWidgets('the signs of the phone can be read on every field', (
    tester,
  ) async {
    for (final (tone, dark, signs) in [
      (FieldTone.green, false, Brightness.light),
      (FieldTone.red, false, Brightness.light),
      (FieldTone.mint, false, Brightness.dark),
      (FieldTone.pill, false, Brightness.dark),
      (FieldTone.mint, true, Brightness.light),
    ]) {
      await show(
        tester,
        EntryPage(
          title: 'T',
          head: PageHead(tone: tone),
          children: const [],
        ),
        dark: dark,
      );
      expect(
        SystemChrome.latestStyle!.statusBarIconBrightness,
        signs,
        reason: '$tone, dark: $dark',
      );
    }
  });

  testWidgets('the arrow back is there only when it is asked for', (
    tester,
  ) async {
    for (final arrow in [true, false]) {
      await show(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EntryPage(
                  title: 'Opened',
                  showBackButton: arrow,
                  children: const [],
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(BackButton), arrow ? findsOneWidget : findsNothing);
      if (arrow) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      } else {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      expect(find.text('Opened'), findsNothing);
    }
  });

  testWidgets('a screen reader hears the title as a heading, not the object', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(
      tester,
      const EntryPage(title: 'My Cases', head: cases, children: []),
    );
    expect(
      tester.getSemantics(find.text('My Cases')),
      matchesSemantics(label: 'My Cases', isHeader: true, namesRoute: true),
    );
    // The object, and Peshawar behind it.
    final pictures = tester.widgetList<Image>(find.byType(Image));
    expect(pictures.map((it) => it.excludeFromSemantics), [true, true]);
    semantics.dispose();
  });
}

/// A part of a page that keeps what is typed itself.
class _Reason extends StatefulWidget {
  const _Reason();

  @override
  State<_Reason> createState() => _ReasonState();
}

class _ReasonState extends State<_Reason> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(controller: _text);
}
