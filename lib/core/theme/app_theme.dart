import 'package:material_ui/material_ui.dart';

/// Semantic colours taken from the approved design reference.
@immutable
class HaqColors extends ThemeExtension<HaqColors> {
  const HaqColors({
    required this.accent,
    required this.mint,
    required this.onMint,
    required this.gold,
    required this.goldLight,
    required this.onGold,
    required this.background,
    required this.card,
    required this.ink,
    required this.mute,
    required this.line,
    required this.urgentBackground,
    required this.urgentBorder,
    required this.urgentInk,
    required this.warningBackground,
    required this.warningInk,
  });

  /// Solid fills behind white text, in both themes.
  static const green = Color(0xFF134E3A);
  static const urgent = Color(0xFFB3261E);
  static const brass = Color(0xFFEDBE5A);
  static const night = Color(0xFF07211A);

  /// Thread colours of Swati embroidery.
  static const magenta = Color(0xFFD4246C);
  static const thread = Color(0xFFE23D2E);

  final Color accent, mint, onMint, gold, goldLight, onGold;
  final Color background, card, ink, mute, line;
  final Color urgentBackground, urgentBorder, urgentInk;
  final Color warningBackground, warningInk;

  static const light = HaqColors(
    accent: green,
    mint: Color(0xFFE3EFE9),
    onMint: green,
    gold: Color(0xFF8A6420),
    goldLight: Color(0xFFF6EBD2),
    onGold: Color(0xFF7B5819),
    background: Color(0xFFF7F9F8),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF13221B),
    mute: Color(0xFF56665E),
    line: Color(0xFFD9E3DD),
    urgentBackground: Color(0xFFFCEDEA),
    urgentBorder: Color(0xFFE8B6B0),
    urgentInk: urgent,
    warningBackground: Color(0xFFFBF3DC),
    warningInk: Color(0xFF5D4307),
  );

  static const dark = HaqColors(
    accent: Color(0xFF67C49E),
    mint: Color(0xFF1A2E25),
    onMint: Color(0xFF67C49E),
    gold: Color(0xFFE7C272),
    goldLight: Color(0xFF3A2F17),
    onGold: Color(0xFFE7C272),
    background: Color(0xFF0F1915),
    card: Color(0xFF15221C),
    ink: Color(0xFFE9F2ED),
    mute: Color(0xFF9BB0A5),
    line: Color(0xFF273930),
    urgentBackground: Color(0xFF3A1815),
    urgentBorder: Color(0xFF6B2C26),
    urgentInk: Color(0xFFFFB4AB),
    warningBackground: Color(0xFF33290F),
    warningInk: Color(0xFFF0D594),
  );

  @override
  HaqColors copyWith() => this;

  @override
  HaqColors lerp(HaqColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

abstract final class AppTheme {
  static const displayFont = 'PlusJakartaSans';
  static const bodyFont = 'Inter';
  static const urduFont = 'NotoSansArabic';

  static final ThemeData light = build(Brightness.light);
  static final ThemeData dark = build(Brightness.dark);

  static ThemeData build(Brightness brightness, {bool urdu = false}) {
    final c = brightness == Brightness.light ? HaqColors.light : HaqColors.dark;
    TextStyle style(
      double size,
      FontWeight weight, {
      bool display = false,
    }) => TextStyle(
      // Urdu letters come from the fallback; Latin names keep their own font.
      fontFamily: display ? displayFont : bodyFont,
      fontFamilyFallback: const [urduFont],
      fontSize: size,
      fontWeight: weight,
      // Urdu letters reach further above and below the line.
      height: urdu ? (display ? 1.55 : 1.75) : (display ? 1.3 : 1.42),
      // Larger text is set tighter. Urdu letters join, so never space them.
      letterSpacing: urdu ? 0 : (display ? size * -0.012 : 0),
      color: c.ink,
    );
    final text = TextTheme(
      headlineSmall: style(24, FontWeight.w800, display: true),
      titleLarge: style(18, FontWeight.w800, display: true),
      titleMedium: style(15.5, FontWeight.w700, display: true),
      titleSmall: style(14.5, FontWeight.w700, display: true),
      bodyLarge: style(14.5, FontWeight.w400),
      bodyMedium: style(13.5, FontWeight.w400),
      bodySmall: style(12, FontWeight.w400).copyWith(color: c.mute),
      labelLarge: style(14, FontWeight.w700),
      labelMedium: style(12.5, FontWeight.w600),
      labelSmall: style(11, FontWeight.w600),
    );
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    final button = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
      textStyle: WidgetStatePropertyAll(
        style(14, FontWeight.w800, display: true),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: HaqColors.green,
            brightness: brightness,
          ).copyWith(
            primary: c.accent,
            onPrimary: brightness == Brightness.light
                ? Colors.white
                : c.background,
            secondary: c.gold,
            surface: c.card,
            onSurface: c.ink,
            onSurfaceVariant: c.mute,
            outline: c.line,
            outlineVariant: c.line,
            error: c.urgentInk,
          ),
      scaffoldBackgroundColor: c.background,
      extensions: [c],
      textTheme: text,
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: button.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? HaqColors.brass.withValues(alpha: 0.45)
                : HaqColors.brass,
          ),
          foregroundColor: const WidgetStatePropertyAll(HaqColors.night),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button.copyWith(
          foregroundColor: WidgetStatePropertyAll(c.ink),
          backgroundColor: WidgetStatePropertyAll(c.card),
          side: WidgetStatePropertyAll(BorderSide(color: c.line)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.background,
        hintStyle: text.bodyMedium?.copyWith(color: c.mute),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: border(c.line),
        enabledBorder: border(c.line),
        focusedBorder: border(c.accent, 1.6),
        errorMaxLines: 3,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.card,
        indicatorColor: c.mint,
        elevation: 0,
        height: urdu ? 68 : 64,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall?.copyWith(
            height: urdu ? 1.5 : null,
            color: states.contains(WidgetState.selected) ? c.accent : c.mute,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 20,
            color: states.contains(WidgetState.selected) ? c.accent : c.mute,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? HaqColors.green : c.line,
        ),
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        // An empty icon keeps the thumb full size when the switch is off.
        thumbIcon: const WidgetStatePropertyAll(Icon(null)),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.card,
        labelStyle: text.labelMedium,
        side: BorderSide(color: c.line),
        shape: const StadiumBorder(),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.accent,
        titleTextStyle: text.labelMedium,
        subtitleTextStyle: text.bodySmall,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

extension HaqThemeContext on BuildContext {
  HaqColors get haq => Theme.of(this).extension<HaqColors>()!;
  TextTheme get text => Theme.of(this).textTheme;
}
