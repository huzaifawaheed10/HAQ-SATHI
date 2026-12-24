import 'package:flutter/rendering.dart' show RenderDecoratedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// The look of the design on every screen: white cards, its heading font and
/// fields in boxes. The screens leave it to the theme.
void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    group('in the $name theme', () {
      late HaqPalette palette;

      Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                palette = HaqPalette.of(context);
                return child;
              },
            ),
          ),
        ),
      );

      testWidgets('a card has the design\'s colour and line', (tester) async {
        await show(tester, const EntryCard(child: Text('Card')));

        final box = tester.renderObject<RenderDecoratedBox>(
          find
              .descendant(
                of: find.byType(EntryCard),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final look = box.decoration as BoxDecoration;
        expect(look.color, palette.card);
        expect((look.border! as Border).top.color, palette.line);
        if (name == 'light') expect(look.color, const Color(0xFFFFFFFF));
      });

      test('sheets, dialogs, menus and the bottom bar are the same', () {
        final colors = theme.colorScheme;
        final card = colors.surface;
        expect(colors.surfaceContainerLow, card);
        expect(colors.surfaceContainer, card);
        expect(colors.surfaceContainerHigh, card);
        expect(theme.scaffoldBackgroundColor, isNot(card));
      });

      testWidgets('headings have their own font, other texts do not', (
        tester,
      ) async {
        await show(tester, const SizedBox());
        final texts = Theme.of(tester.element(find.byType(SizedBox).last))
            .textTheme;

        for (final heading in [
          texts.headlineSmall,
          texts.titleLarge,
          texts.titleMedium,
          texts.titleSmall,
        ]) {
          expect(heading!.fontFamily, 'PlusJakartaSans');
          expect(heading.fontFamilyFallback, contains('NotoNastaliqUrdu'));
          expect(heading.fontWeight, FontWeight.w700);
        }
        for (final text in [
          texts.bodyLarge,
          texts.bodyMedium,
          texts.bodySmall,
          texts.labelLarge,
        ]) {
          expect(text!.fontFamily, 'Inter');
          expect(text.fontFamilyFallback, contains('NotoNastaliqUrdu'));
        }
      });

      test('a field is a box with round corners', () {
        final fields = theme.inputDecorationTheme;
        for (final border in [fields.border, fields.enabledBorder]) {
          expect(
            (border! as OutlineInputBorder).borderRadius,
            BorderRadius.circular(12),
          );
        }
        expect(
          fields.enabledBorder!.borderSide.color,
          theme.colorScheme.outlineVariant,
        );
      });
    });
  }
}
