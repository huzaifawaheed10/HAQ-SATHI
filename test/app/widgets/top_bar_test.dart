import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/design_frames.dart' show loadAppFonts;

/// The design's top bar: one row with the title at its start and a chip or a
/// button at its end.
void main() {
  setUpAll(loadAppFonts);

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    String language = 'en',
    bool dark = false,
    double scale = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: page,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('the title and the chip share one row', (tester) async {
    await show(
      tester,
      const EntryPage(
        title: 'Advocate Profile',
        chip: HaqChip('Verified'),
        children: [Text('Content')],
      ),
    );

    final title = tester.getRect(find.text('Advocate Profile'));
    final chip = tester.getRect(find.text('Verified'));
    expect(title.left, 16);
    expect(chip.right, greaterThan(330));
    expect((title.center.dy - chip.center.dy).abs(), lessThan(2));
    expect(tester.getRect(find.text('Content')).top, lessThan(80));
    // The language is chosen in the settings.
    expect(find.byType(EntryLanguagePill), findsNothing);
    expect(find.byType(EntryBrandWordmark), findsNothing);
  });

  testWidgets('a long title wraps instead of being cut off', (tester) async {
    await show(
      tester,
      const EntryPage(
        title: 'My Cases & History',
        chip: HaqChip('A Synthetic Citizen Name'),
        children: [],
      ),
      scale: 1.3,
    );

    expect(tester.takeException(), isNull);
    final text = tester.widget<RichText>(
      find.descendant(
        of: find.text('My Cases & History'),
        matching: find.byType(RichText),
      ),
    );
    expect(text.maxLines, isNull);
  });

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
    expect(find.byType(EntryLanguagePill), findsOneWidget);
    expect(find.text('HaqSathi', findRichText: true), findsOneWidget);
  });

  testWidgets('the red bar has light letters and light status icons', (
    tester,
  ) async {
    await show(
      tester,
      const EntryPage(
        title: 'Arrest Guide',
        urgent: true,
        chip: HaqChip('SOS Mode', tone: HaqTone.onRed),
        children: [],
      ),
    );

    final title = tester.widget<Text>(find.text('Arrest Guide'));
    expect(title.style!.color, const Color(0xFFFFFFFF));
    expect(SystemChrome.latestStyle!.statusBarIconBrightness, Brightness.light);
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

  testWidgets('a screen reader hears the title as a heading', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, const EntryPage(title: 'Earnings', children: []));
    expect(
      tester.getSemantics(find.text('Earnings')),
      matchesSemantics(label: 'Earnings', isHeader: true, namesRoute: true),
    );
    semantics.dispose();
  });
}
