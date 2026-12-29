import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'entry_header.dart';

/// The colours of a [HaqChip].
enum HaqTone { mint, gold, red, plain, onRed, court }

/// A small label, such as "Verified" at the end of the top bar.
class HaqChip extends StatelessWidget {
  const HaqChip(
    this.label, {
    super.key,
    this.tone = HaqTone.mint,
    this.square = false,
  });

  final String label;
  final HaqTone tone;

  /// Less round, as for the number of an article.
  final bool square;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final (fill, ink) = switch (tone) {
      HaqTone.mint => (p.mint, p.green),
      HaqTone.gold => (p.goldLight, p.goldInk),
      HaqTone.red => (p.redLight, p.redInk),
      HaqTone.plain => (p.card, p.mute),
      HaqTone.onRed => (const Color(0x33FFFFFF), Colors.white),
      HaqTone.court => (p.bg, p.ink),
    };
    final lined = tone == HaqTone.plain || tone == HaqTone.court;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: fill,
        border: lined ? Border.all(color: p.line) : null,
        borderRadius: BorderRadius.circular(square ? 6 : 999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall!.copyWith(
          color: ink,
          fontWeight: tone == HaqTone.court ? FontWeight.w500 : null,
        ),
      ),
    );
  }
}

/// One of several answers, or a filter. The chosen one is filled.
class HaqChoice extends StatelessWidget {
  const HaqChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.soft = false,
    this.quiet = false,
    this.opensList = false,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  /// Light green when it is chosen, not dark green.
  final bool soft;

  /// Grey while it is not chosen, as the pages of the administrator.
  final bool quiet;

  /// Whether a tap opens a list to choose from.
  final bool opensList;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final (fill, ink) = !selected
        ? (p.card, quiet ? p.mute : p.ink)
        : soft
        ? (p.mint, p.green)
        : (HaqPalette.accent, Colors.white);
    return ChoiceChip(
      label: opensList
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(label)),
                Icon(Icons.arrow_drop_down_rounded, size: 18, color: ink),
              ],
            )
          : Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      labelStyle: Theme.of(context).textTheme.labelMedium!.copyWith(
        color: ink,
        fontWeight: selected
            ? FontWeight.w700
            : quiet
            ? FontWeight.w400
            : FontWeight.w600,
      ),
      color: WidgetStatePropertyAll(fill),
      side: BorderSide(color: selected ? fill : p.line),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    );
  }
}

/// The label of the one large button of a screen, in the font of the titles.
class HaqMainLabel extends StatelessWidget {
  const HaqMainLabel(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    textAlign: TextAlign.center,
    style: const TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontFamilyFallback: ['NotoNastaliqUrdu'],
    ),
  );
}

/// A small green button inside a card. It can be tapped in 48 dp around it.
class HaqSmallButton extends StatelessWidget {
  const HaqSmallButton(this.label, {super.key, this.icon, this.onPressed});
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: p.mint,
        foregroundColor: p.green,
        minimumSize: const Size(44, 30),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: Theme.of(context).textTheme.labelLarge!
            .copyWith(fontWeight: FontWeight.w700),
        // The other buttons are higher.
        foregroundBuilder: (_, _, child) => child!,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16), const SizedBox(width: 6)],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

/// A short remark in a green box.
class HaqNote extends StatelessWidget {
  const HaqNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      HaqNoteBox(child: Text(text, style: HaqNoteBox.style(context)));
}

/// The green box of a [HaqNote], for a remark with a link in it.
class HaqNoteBox extends StatelessWidget {
  const HaqNoteBox({super.key, required this.child});
  final Widget child;

  static TextStyle style(BuildContext context) => Theme.of(context)
      .textTheme
      .bodySmall!
      .copyWith(
        color: HaqPalette.of(context).green,
        fontWeight: FontWeight.w500,
      );

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: HaqPalette.of(context).mint,
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}

/// A list with points in front. *Words* between stars are bold.
class HaqBullets extends StatelessWidget {
  const HaqBullets(this.items, {super.key, this.quiet = false});
  final List<String> items;

  /// Small and grey, for what was done before.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final style = quiet
        ? texts.bodySmall!.copyWith(color: p.mute)
        : texts.bodyMedium!;
    final point = quiet
        ? style
        : style.copyWith(color: p.green, fontWeight: FontWeight.w700);
    return Column(
      children: [
        for (final (index, item) in items.indexed) ...[
          if (index > 0) const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Text('•', style: point)),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      for (final (part, words) in item.split('*').indexed)
                        TextSpan(
                          text: words,
                          style: part.isOdd
                              ? const TextStyle(fontWeight: FontWeight.w700)
                              : null,
                        ),
                    ],
                  ),
                  style: style,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A label with a small switch at its end. The whole row can be tapped.
class HaqSwitchRow extends StatelessWidget {
  const HaqSwitchRow({
    super.key,
    required this.label,
    this.detail,
    this.leading,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String? detail;
  final Widget? leading;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final change = onChanged;
    return MergeSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: change == null ? null : () => change(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                if (leading case final leading?) ...[
                  leading,
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: leading == null
                            ? texts.bodyMedium!.copyWith(
                                fontWeight: FontWeight.w500,
                              )
                            : texts.titleSmall,
                      ),
                      if (detail case final detail?)
                        Text(
                          detail,
                          style: texts.bodySmall!.copyWith(color: p.mute),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Material's switch is half as big again as the design's.
                SizedBox(
                  height: 26,
                  child: FittedBox(
                    child: Opacity(
                      opacity: change == null ? 0.5 : 1,
                      child: Switch(
                        value: value,
                        onChanged: change,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        // An icon, also an empty one, makes the knob of a
                        // switch that is off as big as the other.
                        thumbIcon: const WidgetStatePropertyAll(Icon(null)),
                        thumbColor: WidgetStatePropertyAll(
                          value
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).brightness == Brightness.dark
                              ? p.mute
                              : Colors.white,
                        ),
                        trackColor: WidgetStatePropertyAll(
                          value ? p.green : p.line,
                        ),
                        trackOutlineColor: WidgetStatePropertyAll(
                          value ? Colors.transparent : p.mute,
                        ),
                        trackOutlineWidth: const WidgetStatePropertyAll(1),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of a card that opens another page.
class HaqLinkRow extends StatelessWidget {
  const HaqLinkRow({
    super.key,
    this.icon,
    required this.label,
    this.detail,
    this.end,
    this.quiet = false,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final String? detail;

  /// Before the arrow.
  final Widget? end;

  /// The [label] is small and grey, as in a [HaqFact].
  final bool quiet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    // One button for screen readers, with only its own text.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  if (icon case final icon?) ...[
                    Icon(icon, size: 20, color: p.green),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Padding(
                      // Room above and below a text of several lines.
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: quiet
                                ? texts.bodySmall!.copyWith(color: p.mute)
                                : texts.bodyMedium!.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                          ),
                          if (detail case final detail?)
                            Text(
                              detail,
                              style: texts.bodySmall!.copyWith(color: p.mute),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (end case final end?) ...[const SizedBox(width: 8), end],
                  Icon(Icons.chevron_right, size: 20, color: p.mute),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A field with its label above it.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall!.copyWith(
            color: HaqPalette.of(context).mute,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(height: 4),
      Semantics(label: label, child: child),
    ],
  );
}

/// The first letters of a name in a green box.
class HaqInitials extends StatelessWidget {
  const HaqInitials(this.name, {super.key, this.size = 48});
  final String? name;
  final double size;

  /// "Adv. Tariq Mahmood" gives TM: the title is not part of the name.
  static String of(String? name) {
    final words = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.length > 1 && words.first.toLowerCase().startsWith('adv')) {
      words.removeAt(0);
    }
    final letters = words
        .take(2)
        .map((word) => String.fromCharCode(word.runes.first).toUpperCase())
        .join();
    return letters.isEmpty ? '?' : letters;
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HaqPalette.accent,
        borderRadius: BorderRadius.circular(size / 3),
      ),
      child: Text(
        of(name),
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontFamilyFallback: const ['NotoNastaliqUrdu'],
          fontSize: size / 3,
          height: 1.2,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    ),
  );
}

/// A number over what it counts, in a small card.
class HaqMetric extends StatelessWidget {
  const HaqMetric({
    super.key,
    required this.value,
    required this.label,
    this.labelFirst = false,
    this.larger = 0,
    this.corner = 16,
    this.color,
  });

  final String value;
  final String label;

  /// How much larger the number is than on the other cards.
  final double larger;
  final double corner;

  /// The label above the number, at the start, as on Earnings.
  final bool labelFirst;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final texts = Theme.of(context).textTheme;
    final number = Text(
      value,
      textAlign: labelFirst ? TextAlign.start : TextAlign.center,
      style: texts.titleMedium!
          .copyWith(fontWeight: FontWeight.w800, color: color ?? p.ink)
          .apply(fontSizeDelta: larger),
    );
    final name = Text(
      label,
      textAlign: labelFirst ? TextAlign.start : TextAlign.center,
      style: texts.bodySmall!.copyWith(color: p.mute),
    );
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: p.card,
          border: Border.all(color: p.line),
          borderRadius: BorderRadius.circular(corner),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: labelFirst
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.stretch,
          children: labelFirst ? [name, number] : [number, name],
        ),
      ),
    );
  }
}

/// A name at the start of the row and what it is at the end.
class HaqFact extends StatelessWidget {
  const HaqFact(this.label, this.value, {super.key, this.color, this.number});
  final String label;
  final String value;

  /// Of the [label]. It is grey when there is none.
  final Color? color;

  /// The look of the [value]. It is dark and half bold when there is none.
  final TextStyle? number;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall!;
    final end = Text(
      value,
      textAlign: TextAlign.end,
      style: style.copyWith(fontWeight: FontWeight.w600).merge(number),
    );
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label,
              style: style.copyWith(
                color: color ?? HaqPalette.of(context).mute,
              ),
            ),
          ),
          // A number leaves the rest of the row to its label.
          if (value.length > 8) Expanded(child: end) else end,
        ],
      ),
    );
  }
}

/// Small cards next to each other, all as high as the highest.
class HaqRow extends StatelessWidget {
  const HaqRow(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ],
    ),
  );
}

/// A line with a check mark before it.
class HaqCheckLine extends StatelessWidget {
  const HaqCheckLine(this.text, {super.key, this.icon = Icons.check_rounded});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 16, color: HaqPalette.of(context).green),
      const SizedBox(width: 8),
      Expanded(child: Text(text)),
    ],
  );
}

/// An icon in a small coloured box, as on the cards of the first screens.
class HaqIconBox extends StatelessWidget {
  const HaqIconBox(
    this.icon, {
    super.key,
    this.gold = false,
    this.size = 40,
    this.onGreen = false,
  });
  final IconData icon;
  final bool gold;
  final double size;

  /// On a card that is filled green.
  final bool onGreen;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onGreen
            ? const Color(0x26FFFFFF)
            : gold
            ? p.goldLight
            : p.mint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        size: size * .55,
        color: onGreen
            ? Colors.white
            : gold
            ? p.goldInk
            : p.green,
      ),
    );
  }
}

/// The number of an article, in a list or under a question.
String articleChip(String number, {required bool ur}) =>
    ur ? 'آرٹیکل $number' : 'Art. $number';

/// A sentence with links: the words in [square brackets], each with its own
/// entry in [onTap].
class LinkedText extends StatefulWidget {
  const LinkedText(
    this.text, {
    super.key,
    required this.onTap,
    this.textAlign,
    this.style,
  }) : before = '',
       textDirection = null;

  /// [before] as it is, whatever brackets it has, and one link after it.
  LinkedText.after(
    this.before, {
    super.key,
    required String link,
    required VoidCallback onTap,
    this.style,
    this.textDirection,
  }) : text = '[$link]',
       onTap = [onTap],
       textAlign = null;

  final String before;
  final String text;
  final List<VoidCallback?> onTap;
  final TextAlign? textAlign;
  final TextStyle? style;
  final TextDirection? textDirection;

  @override
  State<LinkedText> createState() => _LinkedTextState();
}

class _LinkedTextState extends State<LinkedText> {
  final _taps = <TapGestureRecognizer>[];

  void _release() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _release();
    final p = HaqPalette.of(context);
    final spans = [if (widget.before.isNotEmpty) TextSpan(text: widget.before)];
    for (final part in widget.text.split('[')) {
      final end = part.indexOf(']');
      if (end < 0) {
        spans.add(TextSpan(text: part));
        continue;
      }
      final tap = TapGestureRecognizer()..onTap = widget.onTap[_taps.length];
      _taps.add(tap);
      spans
        ..add(
          TextSpan(
            text: part.substring(0, end),
            style: TextStyle(color: p.green, fontWeight: FontWeight.w700),
            recognizer: tap,
          ),
        )
        ..add(TextSpan(text: part.substring(end + 1)));
    }
    return Text.rich(
      TextSpan(children: spans),
      textAlign: widget.textAlign,
      textDirection: widget.textDirection,
      style:
          widget.style ??
          Theme.of(context).textTheme.bodySmall!.copyWith(color: p.mute),
    );
  }
}

/// What a screen can do besides what the design shows, behind three dots.
class HaqMenu extends StatelessWidget {
  const HaqMenu(this.items, {super.key, this.compact = false, this.color});
  final List<HaqMenuItem> items;

  /// Of the dots, where they do not stand on the page's own colours.
  final Color? color;

  /// On a card, where the dots stand at the end of its first row.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return PopupMenuButton<HaqMenuItem>(
      tooltip: Localizations.localeOf(context).languageCode == 'ur'
          ? 'مزید'
          : 'More',
      icon: Icon(Icons.more_vert, size: 20, color: color ?? p.mute),
      onSelected: (item) => item.onTap(),
      itemBuilder: (_) => [
        for (final item in items)
          PopupMenuItem(
            value: item,
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 20,
                  color: item.danger ? p.redInk : p.green,
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    item.label,
                    style: Theme.of(context).textTheme.bodyMedium!
                        .copyWith(color: item.danger ? p.redInk : p.ink),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

final class HaqMenuItem {
  const HaqMenuItem(this.icon, this.label, this.onTap, {this.danger = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
}

/// Opens [children] from below, under [title].
Future<void> showHaqSheet(
  BuildContext context,
  String title,
  List<Widget> children,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          ...children,
        ],
      ),
    ),
  ),
);

/// The small dark green button in the top bar.
class HaqBarButton extends StatelessWidget {
  const HaqBarButton(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(44, 32),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      textStyle: Theme.of(context).textTheme.labelLarge!
          .copyWith(fontWeight: FontWeight.w700),
      // The other buttons are higher.
      foregroundBuilder: (_, _, child) => child!,
    ),
    child: Text(label, maxLines: 1),
  );
}
