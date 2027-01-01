import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

/// Real fonts, so overflow checks measure what people will see.
Future<void> loadAppFonts() async {
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
    );
  await lucide.load();
  for (final (family, files) in const [
    ('Inter', ['Regular', 'Medium', 'SemiBold', 'Bold']),
    ('PlusJakartaSans', ['Bold', 'ExtraBold']),
    ('NotoSansArabic', ['Regular', 'Medium', 'SemiBold', 'Bold']),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$family-$file.ttf'));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

extension AppHarness on WidgetTester {
  Future<GoRouter> startApp(
    TestWorld world, {
    Size size = const Size(390, 844),
  }) async {
    view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    final container = await world.container();
    addTearDown(container.dispose);
    await pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HaqSathiApp(),
      ),
    );
    await settle();
    return container.read(appRouterProvider);
  }

  /// Like pumpAndSettle, but survives endless progress animations.
  Future<void> settle() async {
    for (var i = 0; i < 12; i++) {
      await pump(const Duration(milliseconds: 60));
    }
  }

  /// Waits for pictures, which only decode in real time.
  Future<void> loadImages() async {
    await runAsync(() async {
      for (final image in find.byType(Image).evaluate().toList()) {
        await precacheImage((image.widget as Image).image, image);
      }
    });
    await settle();
  }

  Future<void> tapText(String label) async {
    final target = find.text(label);
    if (target.evaluate().isEmpty) {
      await scrollUntilVisible(
        target,
        250,
        scrollable: find
            .descendant(
              of: find.byType(ListView).hitTestable().first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await ensureVisible(target.last);
    await settle();
    await tap(target.last);
    await settle();
  }

  Future<void> fill(String label, String value) async {
    final field = find.descendant(
      of: find
          .ancestor(of: find.text(label), matching: find.byType(Column))
          .first,
      matching: find.byType(TextFormField),
    );
    await ensureVisible(field.first);
    await enterText(field.first, value);
    await pump();
  }
}
