import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const Color forestGreen = Color(0xFF134E3A);
  static const Color antiqueGold = Color(0xFFB68938);

  /// Line height for Urdu lines stacked with no gap between them, such as a
  /// name over a subtitle: the full ascent and descent of NotoNastaliqUrdu,
  /// which add up to 2.5 em (Inter's to 1.2 em).
  static const double urduLineHeight = 2.5;

  /// The design's line height for Urdu text (leading-loose). Material has its
  /// own set of sizes for tall scripts such as Urdu, but gives it the English
  /// heights, where letters run into the next line or out of their field.
  static const double _urduTextHeight = 2;

  static final TextTheme _tallScripts = _withHeight(
    Typography.tall2021,
    _urduTextHeight,
  );

  static final ThemeData light = _buildTheme(Brightness.light);
  static final ThemeData dark = _buildTheme(Brightness.dark);

  /// Wraps Material's date or time picker, for the `builder` of its dialog.
  /// The parts of a picker have fixed heights, made for Material's own line
  /// heights: the higher Urdu lines do not fit into them.
  static Widget picker(BuildContext context, Widget? child) {
    final theme = Theme.of(context).brightness == Brightness.light
        ? light
        : dark;
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    return Theme(
      data: theme.copyWith(
        typography: Typography.material2021(
          platform: defaultTargetPlatform,
          colorScheme: theme.colorScheme,
        ),
        // Smaller than Material's, so that every date fits a narrow phone with
        // large text. The Urdu dates are longer.
        datePickerTheme: DatePickerThemeData(
          headerHeadlineStyle: Typography.englishLike2021.headlineSmall
              ?.merge(theme.textTheme.headlineSmall)
              .copyWith(fontSize: urdu ? 21 : null),
        ),
      ),
      child: child!,
    );
  }

  static ThemeData _buildTheme(Brightness brightness) {
    final light = brightness == Brightness.light;
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: forestGreen,
          brightness: brightness,
        ).copyWith(
          secondary: antiqueGold,
          // The design's green (haq-green, haq-greenDark), the same values as
          // HaqPalette.green. The seed alone gives a lighter tone, so default
          // buttons and links did not match the screens that set it by hand.
          primary: light ? forestGreen : const Color(0xFF67C49E),
        );

    return ThemeData(
      fontFamily: 'Inter',
      fontFamilyFallback: const ['NotoNastaliqUrdu'],
      colorScheme: colorScheme,
      brightness: brightness,
      useMaterial3: true,
      typography: Typography.material2021(
        platform: defaultTargetPlatform,
        colorScheme: colorScheme,
        tall: _tallScripts,
      ),
      // The design's page backgrounds (haq-bg, haq-bgDark).
      scaffoldBackgroundColor: light
          ? const Color(0xFFF5F7F5)
          : const Color(0xFF0C1411),
      filledButtonTheme: const FilledButtonThemeData(style: _roomForLabel),
      outlinedButtonTheme: const OutlinedButtonThemeData(style: _roomForLabel),
    );
  }

  /// Material leaves no room above and below the label of a button, so a label
  /// on two lines, or a large Urdu one, touched both edges. A label on one line
  /// at the normal size leaves the button as high as it was.
  static const _roomForLabel = ButtonStyle(foregroundBuilder: _padLabel);

  static Widget _padLabel(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: child);

  static TextTheme _withHeight(TextTheme theme, double height) {
    TextStyle? set(TextStyle? style) => style?.copyWith(height: height);
    return TextTheme(
      displayLarge: set(theme.displayLarge),
      displayMedium: set(theme.displayMedium),
      displaySmall: set(theme.displaySmall),
      headlineLarge: set(theme.headlineLarge),
      headlineMedium: set(theme.headlineMedium),
      headlineSmall: set(theme.headlineSmall),
      titleLarge: set(theme.titleLarge),
      titleMedium: set(theme.titleMedium),
      titleSmall: set(theme.titleSmall),
      bodyLarge: set(theme.bodyLarge),
      bodyMedium: set(theme.bodyMedium),
      bodySmall: set(theme.bodySmall),
      labelLarge: set(theme.labelLarge),
      labelMedium: set(theme.labelMedium),
      labelSmall: set(theme.labelSmall),
    );
  }
}
