import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Colours taken from design/haqsathi_design_reference_final.html (tailwind `haq` palette).
/// Light and dark values follow the design's `dark:` classes.
class HaqPalette {
  const HaqPalette._({
    required this.bg,
    required this.card,
    required this.ink,
    required this.mute,
    required this.line,
    required this.mint,
    required this.green,
    required this.goldLight,
    required this.goldInk,
    required this.redLight,
    required this.redLine,
    required this.redInk,
    required this.open,
    required this.closed,
  });

  static const _light = HaqPalette._(
    bg: Color(0xFFF5F7F5),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF13221B),
    mute: Color(0xFF56665E),
    line: Color(0xFFD9E3DD),
    mint: Color(0xFFE3EFE9),
    green: Color(0xFF134E3A),
    goldLight: Color(0xFFF6EBD2),
    goldInk: Color(0xFF7B5819),
    redLight: Color(0xFFFCEDEA),
    redLine: Color(0xFFE8B6B0),
    redInk: urgentRed,
    open: Color(0xFFB26A00),
    closed: Color(0xFF5F6B66),
  );

  static const _dark = HaqPalette._(
    bg: Color(0xFF0C1411),
    card: Color(0xFF15221C),
    ink: Color(0xFFE9F2ED),
    mute: Color(0xFF9BB0A5),
    line: Color(0xFF273930),
    mint: Color(0xFF1A2E25),
    green: Color(0xFF67C49E),
    goldLight: Color(0xFF3A2F17),
    goldInk: Color(0xFFE7C272),
    redLight: Color(0xFF3B1E1B),
    redLine: Color(0xFF6B3530),
    redInk: Color(0xFFF2B8B5),
    open: Color(0xFFE8A33D),
    closed: Color(0xFF9BB0A5),
  );

  /// The design's urgent red. The design has no dark variant for it.
  static const Color urgentRed = Color(0xFFB3261E);

  /// The design's base green (`bg-haq-green`), used for selected fills in both themes.
  static const Color accent = Color(0xFF134E3A);

  /// The design's gold, for the line of a reminder and money that is due.
  static const Color gold = Color(0xFFB68938);

  final Color bg;
  final Color card;
  final Color ink;
  final Color mute;
  final Color line;
  final Color mint;
  final Color green;

  /// Gold and red chips and boxes. The design has no dark values for them.
  final Color goldLight;
  final Color goldInk;
  final Color redLight;
  final Color redLine;
  final Color redInk;

  /// Admin report status colours. The dark values are chosen here, not from the design.
  final Color open;
  final Color closed;

  static HaqPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;
}

/// Left side of the top bar: "Haq" in ink and "Sathi" in green (design lines 894-895).
class EntryBrandWordmark extends StatelessWidget {
  const EntryBrandWordmark({super.key, this.size = 17});
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: size,
          fontWeight: FontWeight.w800,
          color: p.ink,
        ),
        children: [
          const TextSpan(text: 'Haq'),
          TextSpan(
            text: 'Sathi',
            style: TextStyle(color: p.green),
          ),
        ],
      ),
    );
  }
}

/// End of the top bar: EN / اردو segmented pill (design lines 896-899). The
/// pill is small, so each half can be tapped in 48 dp around it. That area
/// holds the page margin too, which the pill therefore brings along.
class EntryLanguagePill extends StatelessWidget {
  const EntryLanguagePill({
    super.key,
    required this.urdu,
    required this.onSelect,
  });

  final bool urdu;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final atLeftEdge = Directionality.of(context) == TextDirection.rtl;
    return Row(
      // Keep EN before اردو in both locales, as in the design.
      textDirection: TextDirection.ltr,
      mainAxisSize: MainAxisSize.min,
      children: [
        _LanguageSegment(
          label: 'EN',
          selected: !urdu,
          margin: atLeftEdge ? 16 : 0,
          onTap: urdu ? () => onSelect('en') : null,
        ),
        _LanguageSegment(
          label: 'اردو',
          selected: urdu,
          margin: atLeftEdge ? 0 : 16,
          urdu: true,
          onTap: urdu ? null : () => onSelect('ur'),
        ),
      ],
    );
  }
}

/// One half of the pill: EN on the left, اردو on the right.
class _LanguageSegment extends StatelessWidget {
  const _LanguageSegment({
    required this.label,
    required this.selected,
    required this.margin,
    required this.onTap,
    this.urdu = false,
  });

  final String label;
  final bool selected;

  /// Room between this half and the edge of the screen; 0 for the other half.
  final double margin;
  final VoidCallback? onTap;
  final bool urdu;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final line = BorderSide(color: p.line);
    const round = Radius.circular(999);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Align(
            // The halves meet in the middle of the tap areas.
            alignment: urdu ? Alignment.centerLeft : Alignment.centerRight,
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              margin: urdu
                  ? EdgeInsets.only(right: margin)
                  : EdgeInsets.only(left: margin),
              padding: urdu
                  ? const EdgeInsets.fromLTRB(0, 2, 2, 2)
                  : const EdgeInsets.fromLTRB(2, 2, 0, 2),
              decoration: BoxDecoration(
                color: p.bg,
                border: Border(
                  top: line,
                  bottom: line,
                  left: urdu ? BorderSide.none : line,
                  right: urdu ? line : BorderSide.none,
                ),
                borderRadius: urdu
                    ? const BorderRadius.horizontal(right: round)
                    : const BorderRadius.horizontal(left: round),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: selected ? HaqPalette.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: urdu ? 'NotoNastaliqUrdu' : 'Inter',
                      fontSize: urdu ? 12 : 10,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                      // The same 12 dp for both, so that the halves line up.
                      height: urdu ? 1 : 1.2,
                      color: selected ? Colors.white : p.mute,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The golden scales on green.
class HaqLogo extends StatelessWidget {
  const HaqLogo({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: HaqPalette.accent,
      borderRadius: BorderRadius.circular(size / 3),
    ),
    child: Icon(
      Icons.balance,
      size: size * .62,
      color: const Color(0xFFE7C272),
    ),
  );
}

/// The design's top bar: one row with the title, or the name of the app, at its
/// start, and a chip or buttons at its end. It grows with a title that needs
/// two lines, as with large text on a narrow phone.
class HaqTopBar extends StatelessWidget {
  const HaqTopBar({
    super.key,
    required this.title,
    this.wordmark = false,
    this.logo = false,
    this.urgent = false,
    this.leading,
    this.centered = false,
    this.chip,
    this.action,
    this.under,
  });

  final String title;

  /// Whether the [title] stands between [leading] and [chip], and not at the
  /// start.
  final bool centered;

  /// Shows "HaqSathi" in place of the title.
  final bool wordmark;

  /// Shows the scales before it.
  final bool logo;

  /// The red bar of the Emergency Guide.
  final bool urgent;
  final Widget? leading;
  final Widget? chip;

  /// A control at the end. It brings its own area of 48 dp, which holds the
  /// margin of the page too.
  final Widget? action;

  /// A second row, such as the tabs of the administrator.
  final Widget? under;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final ink = urgent ? Colors.white : p.ink;
    final light = urgent || Theme.of(context).brightness == Brightness.dark;
    final heading = Semantics(
      header: true,
      namesRoute: true,
      child: wordmark
          ? const EntryBrandWordmark()
          : Text(
              title,
              textAlign: centered ? TextAlign.center : null,
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontFamilyFallback: const ['NotoNastaliqUrdu'],
                fontSize: urgent ? 16 : 17,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        // Android names the icons, iOS what is behind them.
        statusBarIconBrightness: light ? Brightness.light : Brightness.dark,
        statusBarBrightness: light ? Brightness.dark : Brightness.light,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: urgent ? HaqPalette.urgentRed : p.card,
          border: urgent
              ? null
              : Border(bottom: BorderSide(color: p.line.withValues(alpha: .7))),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: leading == null ? 16 : 0,
                        end: action == null ? 16 : 0,
                      ),
                      child: Row(
                        children: [
                          if (leading case final leading?)
                            IconTheme.merge(
                              data: IconThemeData(color: ink),
                              child: leading,
                            ),
                          if (logo) ...[
                            const HaqLogo(size: 28),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: heading,
                            ),
                          ),
                          if (chip case final chip?) ...[
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.sizeOf(context).width * .5,
                              ),
                              child: chip,
                            ),
                          ],
                          if (action case final action?)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.sizeOf(context).width * .7,
                              ),
                              child: action,
                            ),
                        ],
                      ),
                    ),
                  ),
                  ?under,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
