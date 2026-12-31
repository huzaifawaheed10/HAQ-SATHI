import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/core/theme/haq_palette.dart';
import 'package:haqsathi/core/theme/haq_well.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pixels.dart';

/// The look of the design on every page: paper, its two fonts in their sizes,
/// and fields that are pressed into the paper. The pages leave it to the theme.
void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    group('in the $name theme', () {
      final palette = HaqPalette.forBrightness(theme.brightness);

      Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(body: child),
        ),
      );

      test('pages, dialogs, menus and sheets have the colour of the paper', () {
        final colors = theme.colorScheme;
        for (final color in [
          theme.scaffoldBackgroundColor,
          colors.surface,
          colors.surfaceContainerLow,
          colors.surfaceContainer,
          colors.surfaceContainerHigh,
          theme.dialogTheme.backgroundColor,
          theme.popupMenuTheme.color,
          theme.bottomSheetTheme.backgroundColor,
          theme.snackBarTheme.backgroundColor,
        ]) {
          expect(color, palette.sheet);
        }
        expect(theme.navigationBarTheme.backgroundColor, palette.bar);
        expect(colors.outlineVariant, palette.line);
      });

      test('they have round corners of 24 dp', () {
        const round = Radius.circular(24);
        for (final shape in [
          theme.dialogTheme.shape,
          theme.popupMenuTheme.shape,
          theme.snackBarTheme.shape,
        ]) {
          expect(
            (shape! as RoundedRectangleBorder).borderRadius,
            const BorderRadius.all(round),
          );
        }
        expect(
          (theme.bottomSheetTheme.shape! as RoundedRectangleBorder)
              .borderRadius,
          const BorderRadius.vertical(top: round),
        );
      });

      testWidgets('titles have their own font, other texts do not', (
        tester,
      ) async {
        await show(tester, const SizedBox(key: Key('here')));
        final texts = Theme.of(tester.element(find.byKey(const Key('here'))))
            .textTheme;

        for (final (style, size, line) in [
          (texts.headlineSmall, 26.0, 34.0),
          (texts.titleLarge, 25.0, 31.0),
          (texts.titleMedium, 18.5, 25.0),
          (texts.titleSmall, 17.0, 23.0),
        ]) {
          expect(style!.fontFamily, 'PlusJakartaSans');
          expect(style.fontFamilyFallback, contains('NotoNastaliqUrdu'));
          expect(style.fontWeight, FontWeight.w800);
          expect(style.fontSize, size);
          expect(style.fontSize! * style.height!, closeTo(line, .1));
        }
        expect(texts.labelLarge!.fontFamily, 'PlusJakartaSans');
        expect(texts.labelLarge!.fontWeight, FontWeight.w700);
        for (final (style, size, line) in [
          (texts.bodyLarge, 16.0, 22.0),
          (texts.bodyMedium, 15.5, 23.0),
          (texts.bodySmall, 14.5, 21.0),
          (texts.labelMedium, 14.5, 20.0),
          (texts.labelSmall, 13.5, 18.0),
        ]) {
          expect(style!.fontFamily, 'Inter');
          expect(style.fontFamilyFallback, contains('NotoNastaliqUrdu'));
          expect(style.fontSize, size);
          expect(style.fontSize! * style.height!, closeTo(line, .1));
        }
      });

      test('a field is pressed in and has round corners of 15 dp', () {
        final fields = theme.inputDecorationTheme;
        expect(fields.fillColor, palette.well);
        for (final (border, color, width) in [
          (fields.enabledBorder, palette.edge, 1.5),
          (fields.focusedBorder, HaqPalette.gold, 2.0),
          (fields.errorBorder, palette.redText, 1.5),
          (fields.focusedErrorBorder, palette.redText, 2.0),
        ]) {
          border as WellBorder;
          expect(border.borderRadius, BorderRadius.circular(15));
          expect(border.borderSide, BorderSide(color: color, width: width));
        }
      });

      testWidgets('its upper edge has a shadow', (tester) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await show(
          tester,
          const RepaintBoundary(
            key: Key('page'),
            child: Center(child: SizedBox(width: 200, child: TextField())),
          ),
        );
        final field = tester.getRect(find.byType(TextField));
        expect(field.height, greaterThanOrEqualTo(50));
        final pixels = await Pixels.of(tester, find.byKey(const Key('page')));
        double light(double y) =>
            pixels.at(Offset(field.center.dx, y)).computeLuminance();
        expect(light(field.top + 2.5), lessThan(light(field.center.dy)));
      });
    });
  }
}
