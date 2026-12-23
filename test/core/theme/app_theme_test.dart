import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The text styles a screen gets in [language].
Future<TextTheme> _styles(
  WidgetTester tester,
  String language,
  ThemeData theme,
) async {
  late TextTheme styles;
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          styles = Theme.of(context).textTheme;
          return const SizedBox();
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return styles;
}

void main() {
  // The design sets its Urdu text with a line height of 2 (leading-loose).
  // At Material's 1.12 to 1.5 the tall Nastaliq letters run into the line
  // above and into the edge of the field or button below.
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('Urdu lines are twice as high as the letters '
        '(${theme.brightness.name})', (tester) async {
      final urdu = await _styles(tester, 'ur', theme);
      final english = await _styles(tester, 'en', theme);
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
        expect(style!.height, 2);
        // Only the height differs.
        expect(style.copyWith(height: usual!.height), usual);
        expect(usual.height, lessThanOrEqualTo(1.5));
      }
    });
  }
}
