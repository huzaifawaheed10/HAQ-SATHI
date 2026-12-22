import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const Color forestGreen = Color(0xFF134E3A);
  static const Color antiqueGold = Color(0xFFB68938);

  /// Line height for Urdu lines stacked with no gap between them, such as a
  /// name over a subtitle. NotoNastaliqUrdu's ascent and descent add up to
  /// 2.5 em (Inter's to 1.2 em), so at Material's fixed heights of 1.33 to
  /// 1.5 its letters reach into the line above or below.
  static const double urduLineHeight = 2.5;

  static final ThemeData light = _buildTheme(Brightness.light);
  static final ThemeData dark = _buildTheme(Brightness.dark);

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
      // The design's page backgrounds (haq-bg, haq-bgDark).
      scaffoldBackgroundColor: light
          ? const Color(0xFFF5F7F5)
          : const Color(0xFF0C1411),
    );
  }
}
