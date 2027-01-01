import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/core/theme/haq_key.dart';
import 'package:haqsathi/core/theme/haq_palette.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pixels.dart';

/// Everything that can be pressed is thick. Pressing moves it down by its
/// thickness.
void main() {
  Future<void> show(
    WidgetTester tester,
    Widget Function(BuildContext) child, {
    Brightness brightness = Brightness.light,
    bool still = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: brightness == Brightness.light ? AppTheme.light : AppTheme.dark,
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: page!,
        ),
        home: RepaintBoundary(
          key: const Key('page'),
          child: Scaffold(
            body: Center(
              child: SizedBox(width: 200, child: Builder(builder: child)),
            ),
          ),
        ),
      ),
    );
  }

  Future<Pixels> look(WidgetTester tester) =>
      Pixels.of(tester, find.byKey(const Key('page')));

  final light = HaqPalette.forBrightness(Brightness.light);
  final dark = HaqPalette.forBrightness(Brightness.dark);
  const mainEdge = Color(0xFF092C20);

  /// Away from the letters, in the middle of a button's edge.
  Offset below(WidgetTester tester, Type button, double by) {
    final box = tester.getRect(find.byType(button));
    return Offset(box.left + 40, box.bottom + by);
  }

  testWidgets('the main button is 5 dp thick and goes down when pressed', (
    tester,
  ) async {
    await show(
      tester,
      (_) => FilledButton(onPressed: () {}, child: const Text('Go')),
    );
    expect(tester.getSize(find.byType(FilledButton)).height, 52);
    var pixels = await look(tester);
    expect(pixels.at(below(tester, FilledButton, 3)), looksLike(mainEdge));
    expect(
      pixels.at(below(tester, FilledButton, -4)),
      looksLike(const Color(0xFF154F3B), by: 10),
    );
    final label = tester.getCenter(find.text('Go'));

    final finger = await tester.startGesture(
      tester.getCenter(find.byType(FilledButton)),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(find.text('Go')).dy, label.dy + 5);
    pixels = await look(tester);
    // The edge is gone: the face of the button is there now.
    expect(
      pixels.at(below(tester, FilledButton, 3)),
      looksLike(const Color(0xFF134E3A), by: 10),
    );

    await finger.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(find.text('Go')), label);
  });

  for (final (brightness, p) in [
    (Brightness.light, light),
    (Brightness.dark, dark),
  ]) {
    testWidgets('a quiet button is 4 dp thick, ${brightness.name}', (
      tester,
    ) async {
      await show(
        tester,
        (_) => OutlinedButton(onPressed: () {}, child: const Text('Go')),
        brightness: brightness,
      );
      final pixels = await look(tester);
      expect(pixels.at(below(tester, OutlinedButton, 2)), looksLike(p.keyEdge));
      expect(
        pixels.at(below(tester, OutlinedButton, -5)),
        looksLike(p.key2, by: 10),
      );
      final letters = tester
          .widget<RichText>(
            find.descendant(
              of: find.text('Go'),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style!;
      expect(letters.color, p.keyInk);
      expect(letters.fontFamily, 'PlusJakartaSans');
      expect(letters.fontWeight, FontWeight.w700);
    });

    testWidgets('a button that cannot be pressed is flat and grey, '
        '${brightness.name}', (tester) async {
      await show(
        tester,
        (_) => const FilledButton(onPressed: null, child: Text('Go')),
        brightness: brightness,
      );
      final pixels = await look(tester);
      expect(pixels.at(below(tester, FilledButton, 3)), looksLike(p.sheet));
      expect(pixels.at(below(tester, FilledButton, -8)), looksLike(p.off));
    });
  }

  testWidgets('red is for danger, light red for deleting', (tester) async {
    await show(
      tester,
      (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            style: haqKey(context, kind: KeyKind.danger),
            onPressed: () {},
            child: const Text('Suspend'),
          ),
          const SizedBox(height: 30),
          OutlinedButton(
            style: haqKey(context, kind: KeyKind.quietDanger),
            onPressed: () {},
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    final pixels = await look(tester);
    expect(
      pixels.at(below(tester, FilledButton, 3)),
      looksLike(const Color(0xFF74130D)),
    );
    expect(
      pixels.at(below(tester, OutlinedButton, 2)),
      looksLike(light.quietRedEdge),
    );
  });

  testWidgets('its words come closer to the edges before they break', (
    tester,
  ) async {
    Future<(Rect, Rect)> shown(double? width, {bool icon = false}) async {
      await show(
        tester,
        (_) => Center(
          child: SizedBox(
            width: width,
            child: icon
                ? FilledButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.add),
                    label: const Text('Go on'),
                  )
                : FilledButton(onPressed: () {}, child: const Text('Go on')),
          ),
        ),
      );
      return (
        tester.getRect(find.byType(FilledButton)),
        tester.getRect(find.text('Go on')),
      );
    }

    for (final icon in [false, true]) {
      // As wide as it likes to be: 15 dp at each side.
      final (free, words) = await shown(null, icon: icon);
      expect(free.right - words.right, closeTo(15, .1));
      // 14 dp less: the same words in one line, 8 dp from the edges.
      final (narrow, near) = await shown(free.width - 14, icon: icon);
      expect(near.size, words.size);
      expect(narrow.right - near.right, closeTo(8, .1));
      if (!icon) expect(near.left - narrow.left, closeTo(8, .1));
      expect(narrow.height, free.height);
      // Much less: two lines, and the room at the sides is there again.
      final (small, broken) = await shown(free.width - 20, icon: icon);
      expect(broken.height, greaterThan(words.height * 1.5));
      expect(small.right - broken.right, greaterThanOrEqualTo(14.9));
    }
  });

  testWidgets('a small button can be tapped in 48 dp', (tester) async {
    await show(
      tester,
      (context) => Center(
        child: OutlinedButton(
          style: haqKey(context, kind: KeyKind.quiet, size: KeySize.small),
          onPressed: () {},
          child: const Text('View'),
        ),
      ),
    );
    expect(tester.getSize(find.byType(OutlinedButton)).height, 48);
    final drawn = find.descendant(
      of: find.byType(OutlinedButton),
      matching: find.byType(Material),
    );
    expect(tester.getSize(drawn).height, 42);
  });

  testWidgets('without animations it is down at once', (tester) async {
    await show(
      tester,
      (_) => FilledButton(onPressed: () {}, child: const Text('Go')),
      still: true,
    );
    final label = tester.getCenter(find.text('Go'));
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(FilledButton)),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump();
    expect(tester.getCenter(find.text('Go')).dy, label.dy + 5);
    await finger.up();
    await tester.pump();
  });

  testWidgets('the keyboard shows where it is with a golden line', (
    tester,
  ) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    await show(
      tester,
      (_) => FilledButton(
        autofocus: true,
        onPressed: () {},
        child: const Text('Go'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final box = tester.getRect(find.byType(FilledButton));
    final pixels = await look(tester);
    expect(
      pixels.at(Offset(box.left + 40, box.top - 4.5)),
      looksLike(HaqPalette.gold),
    );
  });
}
