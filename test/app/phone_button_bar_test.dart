import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('no ribbon of Flutter covers the battery of the phone', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(Banner), findsNothing);
  });

  for (final (name, theme, icons, colour) in [
    ('dark', AppTheme.dark, Brightness.light, const Color(0xFF101A15)),
    ('light', AppTheme.light, Brightness.dark, const Color(0xFFFFFFFF)),
  ]) {
    testWidgets("the phone's button bar is $name when the app is", (
      tester,
    ) async {
      late SystemUiOverlayStyle style;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              style = phoneButtonBar(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(style.systemNavigationBarColor, colour);
      expect(style.systemNavigationBarIconBrightness, icons);
      expect(style.systemNavigationBarContrastEnforced, isFalse);
    });
  }
}
