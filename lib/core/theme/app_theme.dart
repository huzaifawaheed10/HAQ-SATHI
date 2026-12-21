import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const Color forestGreen = Color(0xFF134E3A);
  static const Color antiqueGold = Color(0xFFB68938);

  static final ThemeData light = _buildTheme(Brightness.light);
  static final ThemeData dark = _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: forestGreen,
      brightness: brightness,
    ).copyWith(secondary: antiqueGold);

    return ThemeData(
      fontFamily: 'Inter',
      fontFamilyFallback: const ['NotoNastaliqUrdu'],
      colorScheme: colorScheme,
      brightness: brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: brightness == Brightness.light
          ? const Color(0xFFF7F8F6)
          : const Color(0xFF101714),
    );
  }
}
