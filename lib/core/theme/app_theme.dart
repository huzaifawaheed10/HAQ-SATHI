import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import 'haq_brass.dart';
import 'haq_icons.dart';
import 'haq_key.dart';
import 'haq_palette.dart';
import 'haq_well.dart';

/// The look of design/haqsathi-3d-design.html for everything that Material
/// draws. What Material does not have is in lib/app/widgets.
abstract final class AppTheme {
  /// The fonts of the design: one for titles and buttons, one for texts.
  static const titleFont = 'PlusJakartaSans';
  static const textFont = 'Inter';
  static const urduFont = 'NotoNastaliqUrdu';

  /// The design's line height for Urdu text. Material has its own set of sizes
  /// for tall scripts such as Urdu, but gives it the English heights, where
  /// letters run into the next line or out of their field.
  static const double _urduTextHeight = 2.1;

  static final TextTheme _english = _sized(
    Typography.englishLike2021,
    // The title of a page, the big line in its field, the title of a part and
    // a name in a list.
    title: (26, 34),
    big: (25, 31),
    part: (18.5, 25),
    name: (17, 23),
    // A row to tap or what is typed, a text and a small text.
    row: (16, 24),
    text: (15.5, 23),
    small: (14.5, 21),
    // A button, the name of a field and a label.
    button: (16.5, 22),
    field: (14.5, 20),
    label: (13.5, 18),
    tight: .025,
  );

  /// Urdu letters are smaller than English ones of the same size, so its texts
  /// get a little more. Its titles need the height of their lines instead.
  static final TextTheme _tallScripts = _sized(
    Typography.tall2021,
    title: (24, 24 * _urduTextHeight),
    big: (22, 22 * _urduTextHeight),
    part: (18.5, 18.5 * _urduTextHeight),
    name: (17.5, 17.5 * _urduTextHeight),
    row: (17.5, 17.5 * _urduTextHeight),
    text: (17, 17 * _urduTextHeight),
    small: (16, 16 * _urduTextHeight),
    button: (16.5, 16.5 * _urduTextHeight),
    field: (16, 16 * _urduTextHeight),
    label: (14, 14 * _urduTextHeight),
    tight: 0,
  );

  /// For a text in one language, or a large [title], whatever the app speaks.
  /// With the lines of the other one Urdu letters run into each other and
  /// English ones stand far apart.
  static TextStyle linesOf({required bool urdu, bool title = false}) {
    final sizes = urdu ? _tallScripts : _english;
    final text = (title ? sizes.titleLarge : sizes.bodyMedium)!;
    return TextStyle(fontSize: text.fontSize, height: text.height);
  }

  static TextTheme _sized(
    TextTheme theme, {
    required (double, double) title,
    required (double, double) big,
    required (double, double) part,
    required (double, double) name,
    required (double, double) row,
    required (double, double) text,
    required (double, double) small,
    required (double, double) button,
    required (double, double) field,
    required (double, double) label,
    required double tight,
  }) {
    TextStyle set(
      TextStyle? style,
      (double, double) size, [
      double closer = 0,
    ]) => style!.copyWith(
      fontSize: size.$1,
      height: size.$2 / size.$1,
      letterSpacing: closer == 0 ? 0 : -size.$1 * closer,
    );
    return theme.copyWith(
      headlineSmall: set(theme.headlineSmall, title, tight),
      titleLarge: set(theme.titleLarge, big, tight * .8),
      titleMedium: set(theme.titleMedium, part, tight * .4),
      titleSmall: set(theme.titleSmall, name),
      bodyLarge: set(theme.bodyLarge, row),
      bodyMedium: set(theme.bodyMedium, text),
      bodySmall: set(theme.bodySmall, small),
      labelLarge: set(theme.labelLarge, button),
      labelMedium: set(theme.labelMedium, field),
      labelSmall: set(theme.labelSmall, label),
    );
  }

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
      data: _pickers.putIfAbsent((
        theme.brightness,
        urdu,
      ), () => _picker(theme, urdu: urdu)),
      // Its parts do not grow with larger letters than these.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: MediaQuery.sizeOf(context).width < 350 ? 1.1 : 1.3,
        child: child!,
      ),
    );
  }

  /// One for each look. With a new one at every build the date field of
  /// Material would start again from the chosen date.
  static final _pickers = <(Brightness, bool), ThemeData>{};

  static ThemeData _picker(ThemeData theme, {required bool urdu}) {
    final p = HaqPalette.forBrightness(theme.brightness);
    ButtonStyle leave([double room = 0]) =>
        keyStyle(p, KeyKind.quiet, KeySize.small, room: room);
    ButtonStyle take([double room = 0]) =>
        keyStyle(p, KeyKind.main, KeySize.small, room: room);
    final fields = theme.inputDecorationTheme;
    InputBorder gap(InputBorder? line) =>
        (line! as WellBorder).copyWith(gapPadding: 4);
    return theme.copyWith(
      typography: Typography.material2021(
        platform: defaultTargetPlatform,
        colorScheme: theme.colorScheme,
        englishLike: _english,
        tall: _english,
      ),
      // The name of the date field stands on its edge, just below a line, and
      // needs a gap in it.
      inputDecorationTheme: fields.copyWith(
        contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        border: gap(fields.border),
        enabledBorder: gap(fields.enabledBorder),
        disabledBorder: gap(fields.disabledBorder),
        focusedBorder: gap(fields.focusedBorder),
        errorBorder: gap(fields.errorBorder),
        focusedErrorBorder: gap(fields.focusedErrorBorder),
      ),
      // Smaller than Material's, so that every date fits a narrow phone with
      // large text. The Urdu dates are longer.
      datePickerTheme: DatePickerThemeData(
        // The window of the calendar has no room under its buttons.
        cancelButtonStyle: leave(11),
        confirmButtonStyle: take(11),
        headerHeadlineStyle: Typography.englishLike2021.headlineSmall
            ?.merge(theme.textTheme.headlineSmall)
            .copyWith(fontSize: urdu ? 20 : null),
      ),
      timePickerTheme: TimePickerThemeData(
        cancelButtonStyle: leave(),
        confirmButtonStyle: take(),
      ),
    );
  }

  static const _title = TextStyle(
    fontFamily: titleFont,
    fontFamilyFallback: [urduFont],
    fontWeight: FontWeight.w800,
  );

  static const _round = BorderRadius.all(Radius.circular(24));

  static ThemeData _buildTheme(Brightness brightness) {
    final p = HaqPalette.forBrightness(brightness);
    final colors =
        ColorScheme.fromSeed(
          seedColor: HaqPalette.accent,
          brightness: brightness,
        ).copyWith(
          primary: p.green,
          secondary: HaqPalette.gold,
          surface: p.sheet,
          surfaceContainerLow: p.sheet,
          surfaceContainer: p.sheet,
          surfaceContainerHigh: p.sheet,
          surfaceContainerHighest: p.mint,
          onSurface: p.ink,
          onSurfaceVariant: p.mute,
          outline: p.edge,
          outlineVariant: p.line,
          primaryContainer: p.chosen,
          onPrimaryContainer: Colors.white,
          secondaryContainer: p.tab,
          onSecondaryContainer: p.green,
          tertiaryContainer: p.chosen,
          onTertiaryContainer: Colors.white,
          error: p.redText,
          errorContainer: p.redBack,
          onErrorContainer: p.redInk,
        );
    final shadow = p.shade.withValues(alpha: .15);
    WellBorder well(Color line, double width) => WellBorder(
      borderSide: BorderSide(color: line, width: width),
      shade: shadow,
    );

    return ThemeData(
      fontFamily: textFont,
      fontFamilyFallback: const [urduFont],
      colorScheme: colors,
      brightness: brightness,
      useMaterial3: true,
      typography: Typography.material2021(
        platform: defaultTargetPlatform,
        colorScheme: colors,
        englishLike: _english,
        tall: _tallScripts,
      ),
      scaffoldBackgroundColor: p.sheet,
      textTheme: TextTheme(
        headlineLarge: _title,
        headlineMedium: _title,
        headlineSmall: _title,
        titleLarge: _title,
        titleMedium: _title,
        titleSmall: _title,
        bodyLarge: const TextStyle(fontWeight: FontWeight.w500),
        labelLarge: _title.copyWith(fontWeight: FontWeight.w700),
        labelMedium: const TextStyle(fontWeight: FontWeight.w600),
        labelSmall: const TextStyle(fontWeight: FontWeight.w600),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(HaqIcons.back),
        closeButtonIconBuilder: (_) => const Icon(HaqIcons.close),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        // In a field for several lines the label stands on the first one.
        alignLabelWithHint: true,
        filled: true,
        fillColor: p.well,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 13,
        ),
        hintStyle: TextStyle(color: p.mute),
        errorStyle: TextStyle(
          color: p.redText,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        errorMaxLines: 8,
        helperMaxLines: 8,
        hintMaxLines: 8,
        border: well(p.edge, 1.5),
        enabledBorder: well(p.edge, 1.5),
        disabledBorder: well(p.line, 1.5),
        focusedBorder: well(HaqPalette.gold, 2),
        errorBorder: well(p.redText, 1.5),
        focusedErrorBorder: well(p.redText, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: keyStyle(p, KeyKind.main, KeySize.normal),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: keyStyle(p, KeyKind.quiet, KeySize.normal),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.green,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: p.bar,
        indicatorColor: p.tab,
        indicatorShape: const TabPad(shade: Color(0x47134E3A)),
        labelPadding: const EdgeInsets.only(top: 3),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 23,
            color: states.contains(WidgetState.selected) ? p.green : p.mute,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? p.green : p.mute,
          );
        }),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 12,
        trackShape: BrassTrack(p),
        thumbShape: const BrassThumb(),
        overlayShape: SliderComponentShape.noOverlay,
        showValueIndicator: ShowValueIndicator.never,
        tickMarkShape: SliderTickMarkShape.noTickMark,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.green,
        linearTrackColor: p.track,
        linearMinHeight: 6,
        borderRadius: const BorderRadius.all(Radius.circular(3)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.sheet,
        shape: const RoundedRectangleBorder(borderRadius: _round),
        insetPadding: const EdgeInsets.all(20),
        // The room under the buttons is for their edge and shadow too.
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.sheet,
        shape: const RoundedRectangleBorder(borderRadius: _round),
        menuPadding: const EdgeInsets.symmetric(vertical: 12),
        elevation: 12,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.sheet,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.sheet,
        contentTextStyle: TextStyle(
          fontFamily: textFont,
          fontFamilyFallback: const [urduFont],
          fontSize: 15.5,
          color: p.ink,
        ),
        actionTextColor: p.green,
        behavior: SnackBarBehavior.floating,
        elevation: 12,
        shape: const RoundedRectangleBorder(borderRadius: _round),
      ),
      dividerTheme: DividerThemeData(color: p.line, space: 1, thickness: 1),
    );
  }
}
