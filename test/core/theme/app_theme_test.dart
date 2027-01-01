import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_fonts.dart';

/// The theme a screen gets in [language], or a picker that opens over it.
Future<ThemeData> _themeIn(
  WidgetTester tester,
  String language,
  ThemeData theme, {
  bool picker = false,
}) async {
  late ThemeData found;
  final reader = Builder(
    builder: (context) {
      found = Theme.of(context);
      return const SizedBox();
    },
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: picker
          ? Builder(builder: (context) => AppTheme.picker(context, reader))
          : reader,
    ),
  );
  await tester.pumpAndSettle();
  return found;
}

void main() {
  setUpAll(loadAppFonts);

  // The design sets its Urdu text with a line height of 2.1. At Material's 1.12
  // to 1.5 the tall Nastaliq letters run into the line above and into the edge
  // of the field or button below.
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('Urdu lines are more than twice as high as the letters '
        '(${theme.brightness.name})', (tester) async {
      final urdu = (await _themeIn(tester, 'ur', theme)).textTheme;
      final english = (await _themeIn(tester, 'en', theme)).textTheme;
      for (final (style, usual) in [
        (urdu.titleLarge, english.titleLarge),
        (urdu.titleMedium, english.titleMedium),
        (urdu.titleSmall, english.titleSmall),
        (urdu.bodyLarge, english.bodyLarge),
        (urdu.bodyMedium, english.bodyMedium),
        (urdu.bodySmall, english.bodySmall),
        (urdu.labelLarge, english.labelLarge),
        (urdu.labelMedium, english.labelMedium),
      ]) {
        expect(style!.height, 2.1);
        // Its letters are not drawn closer together than they are made.
        expect(style.letterSpacing, 0);
        expect(style.fontWeight, usual!.fontWeight);
        expect(style.color, usual.color);
        expect(usual.height, lessThanOrEqualTo(1.5));
      }
      // Its letters are smaller than English ones of the same size, so the
      // text is larger. The high lines of the titles need the room instead.
      for (final (style, usual) in [
        (urdu.bodyLarge, english.bodyLarge),
        (urdu.bodyMedium, english.bodyMedium),
        (urdu.bodySmall, english.bodySmall),
        (urdu.labelMedium, english.labelMedium),
      ]) {
        expect(style!.fontSize, usual!.fontSize! + 1.5);
        expect(style.fontSize, inInclusiveRange(16, 19));
      }
    });

    testWidgets('a picker keeps the colours and fonts of the app in Urdu, with '
        'the usual lines (${theme.brightness.name})', (tester) async {
      final picker = await _themeIn(tester, 'ur', theme, picker: true);
      final english = await _themeIn(tester, 'en', theme);
      expect(picker.colorScheme, theme.colorScheme);
      expect(picker.textTheme.displayLarge, english.textTheme.displayLarge);
      expect(picker.textTheme.bodyLarge, english.textTheme.bodyLarge);
    });
  }

  testWidgets('the name of the date field is clear of the line above it', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 825);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('ur'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDatePicker(
              context: context,
              initialEntryMode: DatePickerEntryMode.input,
              initialDate: DateTime(2027, 1, 5),
              firstDate: DateTime(2026),
              lastDate: DateTime(2030),
              builder: AppTheme.picker,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '99');
    await tester.tap(find.byType(TextButton).last);
    await tester.pumpAndSettle();
    final name = tester.getRect(find.text('تاریخ درج کریں'));
    final line = tester.getRect(find.byType(Divider).first);
    expect(name.top, greaterThanOrEqualTo(line.center.dy));
  });

  // The date field of Material starts again from the date that is chosen when
  // its theme changes.
  testWidgets('a picker keeps what is typed when the window changes', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 825);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDatePicker(
              context: context,
              initialEntryMode: DatePickerEntryMode.input,
              initialDate: DateTime(2027, 1, 5),
              firstDate: DateTime(2026),
              lastDate: DateTime(2030),
              builder: AppTheme.picker,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '02/11/20');
    await tester.pump();
    tester.view.physicalSize = const Size(390, 700);
    await tester.pumpAndSettle();
    expect(find.text('02/11/20'), findsOneWidget);
  });
}
