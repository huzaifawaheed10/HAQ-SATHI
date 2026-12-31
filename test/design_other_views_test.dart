import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/design_checks.dart';
import 'support/design_frames.dart';

/// What the app shows besides the screens of the design, in four files that run
/// side by side.
void main() {
  setUpAll(loadAppFonts);
  checkDesign(quarterOfViews(1));

  // The picker opens on one date. The others are laid out in its headline, at
  // the largest text size that Material gives this line.
  for (final language in ['en', 'ur']) {
    for (final (held, size) in const [
      ('upright', Size(360, 640)),
      ('sideways', Size(640, 360)),
    ]) {
      testWidgets('S19 date: every date fits in $language, $held', (
        tester,
      ) async {
        final picker = otherViews.firstWhere((view) => view.name == 'S19 date');
        await picker.pump(tester, locale: Locale(language));
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pump();

        final words = MaterialLocalizations.of(
          tester.element(find.byType(DatePickerDialog)),
        );
        final headline = tester.renderObject<RenderParagraph>(
          find.text(words.formatMediumDate(longestDate()), findRichText: true),
        );
        final line = TextPainter(
          textDirection: headline.textDirection,
          textScaler: headline.textScaler,
          maxLines: headline.maxLines,
          locale: headline.locale,
        );
        addTearDown(line.dispose);
        final cutOff = <String>{};
        // In 28 years, each day of the year falls on every weekday.
        for (var i = 0; i < 28 * 366; i++) {
          final date = words.formatMediumDate(DateTime(2001, 1, 1 + i));
          line
            ..text = TextSpan(text: date, style: headline.text.style)
            ..layout(maxWidth: headline.constraints.maxWidth);
          if (line.didExceedMaxLines) cutOff.add(date);
        }
        expect(cutOff, isEmpty);
      });
    }
  }
}
