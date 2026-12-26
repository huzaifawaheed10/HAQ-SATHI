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
    open: Color(0xFFE8A33D),
    closed: Color(0xFF9BB0A5),
  );

  /// The design's urgent red. The design has no dark variant for it.
  static const Color urgentRed = Color(0xFFB3261E);

  /// The design's base green (`bg-haq-green`), used for selected fills in both themes.
  static const Color accent = Color(0xFF134E3A);

  final Color bg;
  final Color card;
  final Color ink;
  final Color mute;
  final Color line;
  final Color mint;
  final Color green;

  /// Admin report status colours. The dark values are chosen here, not from the design.
  final Color open;
  final Color closed;

  static HaqPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;
}

/// Left side of the top bar: "Haq" in ink and "Sathi" in green (design lines 894-895).
class EntryBrandWordmark extends StatelessWidget {
  const EntryBrandWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 17,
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
                      fontWeight: FontWeight.w700,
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

/// Screen heading strip shown under the top bar.
///
/// [EntryScreenHeader.neutral] is the bordered "Ask Rights" row with a mint
/// pill (design line 1791). [EntryScreenHeader.urgent] is the red bar with a
/// white pill (design lines 1004-1006).
class EntryScreenHeader extends StatelessWidget {
  const EntryScreenHeader.neutral({
    super.key,
    required this.title,
    required this.pill,
    this.action,
  }) : _urgent = false;

  const EntryScreenHeader.urgent({
    super.key,
    required this.title,
    required this.pill,
    this.action,
  }) : _urgent = true;

  final String title;

  /// Pill label. Null hides the pill.
  final String? pill;

  /// Optional control at the end of the row, such as a link to another
  /// screen. It brings its own 48 dp touch target.
  final Widget? action;
  final bool _urgent;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final titleStyle = TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontFamilyFallback: const ['NotoNastaliqUrdu'],
      fontSize: _urgent ? 16 : 17,
      fontWeight: FontWeight.w800,
      color: _urgent ? Colors.white : p.ink,
    );
    final label = pill;
    final pillLabel = label == null
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _urgent ? const Color(0x33FFFFFF) : p.mint,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontFamilyFallback: const ['NotoNastaliqUrdu'],
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: _urgent ? Colors.white : p.green,
              ),
            ),
          );

    final trailing = action;
    // With an action, the row is at least as tall as its 48 dp target, so the
    // vertical padding moves onto the title to keep the strip compact.
    final titleText = Text(
      title,
      style: titleStyle,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: trailing == null ? 10 : 0,
      ),
      decoration: _urgent
          ? const BoxDecoration(color: HaqPalette.urgentRed)
          : BoxDecoration(
              color: p.card,
              border: Border(
                bottom: BorderSide(color: p.line.withValues(alpha: 0.7)),
              ),
            ),
      child: Row(
        children: [
          Expanded(
            child: trailing == null
                ? titleText
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: titleText,
                  ),
          ),
          if (pillLabel != null) ...[const SizedBox(width: 8), pillLabel],
          if (trailing != null) ...[
            const SizedBox(width: 8),
            // Large text must leave room for the title.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.65,
              ),
              child: trailing,
            ),
          ],
        ],
      ),
    );
  }
}
