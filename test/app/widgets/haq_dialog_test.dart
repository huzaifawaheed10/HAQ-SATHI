import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_dialog.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_fonts.dart';

/// The small windows that ask before something happens.
void main() {
  setUpAll(loadAppFonts);

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('its text is clear of the round corners, text size $scale', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(360, 825);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final (title, content) in const [
        ('Cancel this request?', 'The lawyer will be told.'),
        ('Discard this case?', null),
        (null, 'The photo could not be loaded.'),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.light,
            home: HaqDialog(
              title: title == null ? null : Text(title),
              content: content == null ? null : Text(content),
              actions: [
                FilledButton(onPressed: () {}, child: const Text('Continue')),
              ],
            ),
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
        final texts = [?title, ?content].map(find.text).map(tester.getRect);
        for (final text in texts) {
          expect(text.left - window.left, inInclusiveRange(16, 24));
          expect(window.right - text.right, greaterThanOrEqualTo(16));
        }
        expect(texts.first.top - window.top, greaterThanOrEqualTo(16));
      }
    });
  }
}
