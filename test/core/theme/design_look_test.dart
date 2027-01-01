import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/core/theme/haq_key.dart';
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
          (texts.bodyLarge, 16.0, 24.0),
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

      // Only the date that is typed in Material's own window has its label
      // there.
      testWidgets('its line makes room for a label that stands on it', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final border = theme.inputDecorationTheme.errorBorder! as WellBorder;
        await show(
          tester,
          RepaintBoundary(
            key: const Key('page'),
            child: Center(
              child: SizedBox(
                width: 200,
                height: 50,
                child: CustomPaint(painter: _LabelOnLine(border)),
              ),
            ),
          ),
        );
        final box = tester.getRect(find.byType(CustomPaint).last);
        final pixels = await Pixels.of(tester, find.byKey(const Key('page')));
        bool isLine(double x) {
          final color = pixels.at(Offset(box.left + x, box.top + 1));
          return color.r > color.g * 1.5;
        }

        expect(isLine(150), isTrue);
        expect([
          for (var x = 15.0; x < 80; x += 5) isLine(x),
        ], everyElement(false));
      });

      test('what Material draws by itself has the colours of the design', () {
        final colors = theme.colorScheme;
        for (final (back, front) in [
          (colors.primaryContainer, colors.onPrimaryContainer),
          (colors.tertiaryContainer, colors.onTertiaryContainer),
        ]) {
          expect(back, palette.chosen);
          expect(front, Colors.white);
        }
        expect(colors.surfaceContainerHighest, palette.mint);
      });

      for (final (what, open) in [
        (
          'date',
          (BuildContext context) => showDatePicker(
            context: context,
            firstDate: DateTime(2026),
            lastDate: DateTime(2028),
            initialDate: DateTime(2027),
            builder: AppTheme.picker,
          ),
        ),
        (
          'time',
          (BuildContext context) => showTimePicker(
            context: context,
            initialTime: const TimeOfDay(hour: 10, minute: 30),
            builder: AppTheme.picker,
          ),
        ),
      ]) {
        testWidgets('a $what is chosen with thick buttons', (tester) async {
          await show(
            tester,
            Builder(
              builder: (context) => TextButton(
                onPressed: () => open(context),
                child: const Text('Choose'),
              ),
            ),
          );
          await tester.tap(find.text('Choose'));
          await tester.pumpAndSettle();
          for (final (label, kind) in [
            ('Cancel', KeyKind.quiet),
            ('OK', KeyKind.main),
          ]) {
            final button = tester.widget<TextButton>(
              find.widgetWithText(TextButton, label),
            );
            final shape = button.style?.shape?.resolve(const {});
            expect(shape, isA<KeyShape>());
            shape as KeyShape;
            // With its thickness it stands clear of the window's edge.
            final key = tester.getRect(
              find.descendant(
                of: find.widgetWithText(TextButton, label),
                matching: find.byType(Material),
              ),
            );
            final window = tester.getRect(
              find
                  .descendant(
                    of: find.byType(Dialog),
                    matching: find.byType(Material),
                  )
                  .first,
            );
            expect(
              window.bottom - key.bottom + shape.room,
              greaterThanOrEqualTo(11),
            );
            expect(shape.look.edge, KeyLook.of(palette, kind).edge);
          }
        });
      }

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

/// A field whose label stands on its upper line, from 15 to 85 dp.
class _LabelOnLine extends CustomPainter {
  const _LabelOnLine(this.border);
  final WellBorder border;

  @override
  void paint(Canvas canvas, Size size) => border.paint(
    canvas,
    Offset.zero & size,
    gapStart: 15,
    gapExtent: 70,
    gapPercentage: 1,
    textDirection: TextDirection.ltr,
  );

  @override
  bool shouldRepaint(_LabelOnLine old) => old.border != border;
}
