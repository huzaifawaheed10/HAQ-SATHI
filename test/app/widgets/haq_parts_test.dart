import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/design_frames.dart' show loadAppFonts;

/// The small parts that the screens of the design share.
void main() {
  setUpAll(loadAppFonts);

  late HaqPalette palette;
  Future<void> show(WidgetTester tester, Widget child, {bool dark = false}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: dark ? AppTheme.dark : AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                palette = HaqPalette.of(context);
                return Center(child: child);
              },
            ),
          ),
        ),
      );

  Color? backgroundOf(WidgetTester tester, Type type) =>
      (tester
                  .widget<Container>(
                    find
                        .descendant(
                          of: find.byType(type),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration!
              as BoxDecoration)
          .color;

  testWidgets('a chip is mint, gold or red', (tester) async {
    await show(tester, const HaqChip('Verified'));
    expect(backgroundOf(tester, HaqChip), palette.mint);
    expect(
      tester.widget<Text>(find.text('Verified')).style!.color,
      palette.green,
    );

    await show(tester, const HaqChip('Pending', tone: HaqTone.gold));
    expect(backgroundOf(tester, HaqChip), palette.goldLight);

    await show(tester, const HaqChip('1 Open', tone: HaqTone.red));
    expect(backgroundOf(tester, HaqChip), palette.redLight);
  });

  testWidgets('a switch is small, and the whole row can be tapped', (
    tester,
  ) async {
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

    expect(
      tester.getSize(find.byType(HaqSwitchRow)).height,
      greaterThanOrEqualTo(48),
    );
    final box = tester.renderObject<RenderBox>(find.byType(Switch));
    expect(
      box.localToGlobal(box.size.bottomRight(Offset.zero)).dy -
          box.localToGlobal(Offset.zero).dy,
      lessThan(32),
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

  testWidgets('a switch that is off looks like the design: a white knob on a '
      'light track', (tester) async {
    for (final (value, dark) in [
      (false, false),
      (true, false),
      (false, true),
      (true, true),
    ]) {
      await show(
        tester,
        HaqSwitchRow(label: 'Dark mode', value: value, onChanged: (_) {}),
        dark: dark,
      );
      await tester.pumpAndSettle();
      final toggle = tester.widget<Switch>(find.byType(Switch));
      final states = {if (value) WidgetState.selected};
      expect(
        toggle.trackColor!.resolve(states),
        value ? palette.green : palette.line,
      );
      if (!dark) expect(toggle.thumbColor!.resolve(states), Colors.white);
      // Its edge can be told from a white card.
      if (!value) {
        expect(toggle.trackOutlineColor!.resolve(states), palette.mute);
      }
    }
  });

  testWidgets('a switch that cannot be used does not react', (tester) async {
    await show(
      tester,
      const HaqSwitchRow(label: 'Off', value: false, onChanged: null),
    );
    await tester.tap(find.text('Off'));
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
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
      tester.getRect(find.text('Case title')).bottom,
      lessThan(tester.getRect(find.byType(TextField)).top),
    );
    expect(tester.getSemantics(find.byType(EditableText)).label, 'Case title');
    semantics.dispose();
  });
}
