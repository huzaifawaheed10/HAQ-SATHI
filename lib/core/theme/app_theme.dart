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

  /// The sizes of the design. Urdu letters are smaller than English ones of the
  /// same size, so they get a little more.
  static final TextTheme _english = _sized(Typography.englishLike2021, 0);
  static final TextTheme _tallScripts = _withHeight(
    _sized(Typography.tall2021, 1.5),
    _urduTextHeight,
  );

  static TextTheme _sized(TextTheme theme, double more) => theme.copyWith(
    headlineSmall: theme.headlineSmall?.copyWith(
      fontSize: 19 + more,
      letterSpacing: 0,
    ),
    titleLarge: theme.titleLarge?.copyWith(
      fontSize: 17 + more,
      letterSpacing: 0,
    ),
    titleMedium: theme.titleMedium?.copyWith(
      fontSize: 14 + more,
      letterSpacing: 0,
    ),
    titleSmall: theme.titleSmall?.copyWith(
      fontSize: 13 + more,
      letterSpacing: 0,
    ),
    bodyLarge: theme.bodyLarge?.copyWith(fontSize: 13 + more, letterSpacing: 0),
    bodyMedium: theme.bodyMedium?.copyWith(
      fontSize: 12.5 + more,
      letterSpacing: 0,
    ),
    bodySmall: theme.bodySmall?.copyWith(
      fontSize: 11.5 + more,
      letterSpacing: 0,
    ),
    labelLarge: theme.labelLarge?.copyWith(
      fontSize: 13 + more,
      letterSpacing: 0,
    ),
    labelMedium: theme.labelMedium?.copyWith(
      fontSize: 11.5 + more,
      letterSpacing: 0,
    ),
    labelSmall: theme.labelSmall?.copyWith(
      fontSize: 11 + more,
      letterSpacing: 0,
    ),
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
          englishLike: _english,
          tall: _english,
        ),
        // Smaller than Material's, so that every date fits a narrow phone with
        // large text. The Urdu dates are longer.
        datePickerTheme: DatePickerThemeData(
          headerHeadlineStyle: Typography.englishLike2021.headlineSmall
              ?.merge(theme.textTheme.headlineSmall)
              .copyWith(fontSize: urdu ? 20 : null),
        ),
      ),
      child: child!,
    );
  }

  /// The design's headings (font-display): the titles of screens, of their
  /// parts and of cards.
  static const _heading = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontFamilyFallback: ['NotoNastaliqUrdu'],
    fontWeight: FontWeight.w700,
  );

  /// The design's fields are boxes with round corners.
  static const _field = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );

  static ThemeData _buildTheme(Brightness brightness) {
    final light = brightness == Brightness.light;
    // The design's cards, sheets and bars (white, haq-cardDark) and the lines
    // around them (haq-line, haq-lineDark), the same values as in HaqPalette.
    final card = light ? const Color(0xFFFFFFFF) : const Color(0xFF15221C);
    final line = light ? const Color(0xFFD9E3DD) : const Color(0xFF273930);
    final mute = light ? const Color(0xFF56665E) : const Color(0xFF9BB0A5);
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
          // The seed gives all of these a light green tint.
          surface: card,
          surfaceContainerLow: card,
          surfaceContainer: card,
          surfaceContainerHigh: card,
          outlineVariant: line,
          // The soft buttons and the selected tab of the bottom bar.
          secondaryContainer: light
              ? const Color(0xFFE3EFE9)
              : const Color(0xFF1A2E25),
          onSecondaryContainer: light ? forestGreen : const Color(0xFF67C49E),
          onSurface: light ? const Color(0xFF13221B) : const Color(0xFFE9F2ED),
          onSurfaceVariant: mute,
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
        englishLike: _english,
        tall: _tallScripts,
      ),
      // The design's screens (phone-frame), a little lighter than the fields.
      scaffoldBackgroundColor: light
          ? const Color(0xFFF7F9F8)
          : const Color(0xFF0F1915),
      textTheme: const TextTheme(
        headlineLarge: _heading,
        headlineMedium: _heading,
        headlineSmall: _heading,
        titleLarge: _heading,
        titleMedium: _heading,
        titleSmall: _heading,
        labelLarge: TextStyle(fontWeight: FontWeight.w700),
        labelMedium: TextStyle(fontWeight: FontWeight.w600),
        labelSmall: TextStyle(fontWeight: FontWeight.w700),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        // In a field for several lines the label stands on the first one.
        alignLabelWithHint: true,
        filled: true,
        fillColor: light ? const Color(0xFFF5F7F5) : const Color(0xFF0C1411),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: _field,
        enabledBorder: _field.copyWith(borderSide: BorderSide(color: line)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: _button(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? line.withValues(alpha: light ? .6 : 1)
                : null,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? mute : null,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _button(
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? colorScheme.onSurface.withValues(alpha: .38)
                : colorScheme.onSurface,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: line)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        elevation: 0,
        backgroundColor: card,
        indicatorColor: colorScheme.secondaryContainer,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? colorScheme.primary
                : mute,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colorScheme.primary : mute,
          );
        }),
      ),
      // The circle stands at the edge of its row, as the boxes of the filters.
      radioTheme: const RadioThemeData(
        visualDensity: VisualDensity(horizontal: VisualDensity.minimumDensity),
      ),
      dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
    );
  }

  /// Material leaves no room above and below the label of a button, so a label
  /// on two lines, or a large Urdu one, touched both edges. A label on one line
  /// at the normal size leaves the button as high as it was.
  static ButtonStyle _button({
    WidgetStateProperty<Color?>? backgroundColor,
    WidgetStateProperty<Color?>? foregroundColor,
    WidgetStateProperty<BorderSide?>? side,
  }) => ButtonStyle(
    foregroundBuilder: _padLabel,
    minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    backgroundColor: backgroundColor,
    foregroundColor: foregroundColor,
    side: side,
  );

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
