import 'dart:async';
import 'dart:ui' show clampDouble;

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/haq_brass.dart';
import '../../core/theme/haq_icons.dart';
import '../../core/theme/haq_key.dart';
import 'beside_or_below.dart';
import 'entry_header.dart';

export '../../core/theme/haq_key.dart'
    show KeyKind, KeySize, haqKey, keyLetters;

/// One of several answers, or a filter. The chosen one is dark green and
/// pushed in.
class HaqChoice extends StatelessWidget {
  const HaqChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.opensList = false,
    this.size = KeySize.small,
    this.side = 15,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  /// Whether a tap opens a list to choose from.
  final bool opensList;

  final KeySize size;

  /// From the edge to the words.
  final double side;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: switch (onSelected) {
          final choose? => () => choose(!selected),
          null => null,
        },
        style: choiceKey(
          context,
          chosen: selected,
          onField: OnField.of(context) != null,
          size: size,
          padding: EdgeInsetsDirectional.only(
            start: side,
            end: opensList ? 9 : side,
          ),
        ),
        child: opensList
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(label, textAlign: TextAlign.center)),
                  const Icon(HaqIcons.down, size: 18),
                ],
              )
            : Text(label, textAlign: TextAlign.center),
      ),
    ),
  );
}

/// A small button beside or under a text.
class HaqSmallButton extends StatelessWidget {
  const HaqSmallButton(this.label, {super.key, this.icon, this.onPressed});
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: haqKey(
      context,
      kind: KeyKind.quiet,
      size: KeySize.small,
      padding: EdgeInsetsDirectional.only(
        start: icon == null ? 15 : 11,
        end: 15,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 6)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    ),
  );
}

/// Two buttons, or two fields, side by side. With large letters, or on a narrow
/// phone, they stand under each other.
class HaqKeyPair extends StatelessWidget {
  const HaqKeyPair(
    this.first,
    this.second, {
    super.key,
    this.gap = 10,
    this.from = 340,
  });
  final Widget first;
  final Widget second;
  final double gap;

  /// The width of the phone from which there is room for both.
  final double from;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return EqualColumns(
      gap: gap,
      beside: media.textScaler.scale(16) <= 21 && media.size.width >= from,
      children: [first, second],
    );
  }
}

/// The switch of the design: a pressed-in track, with a brass ball when it is
/// on and a white one when it is off. The row around it can be tapped.
class HaqSwitch extends StatelessWidget {
  const HaqSwitch({super.key, required this.value, this.enabled = true});
  final bool value;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: enabled ? 1 : .5,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: value ? 1 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      builder: (context, place, _) => CustomPaint(
        size: const Size(58, 34),
        painter: _SwitchPainter(
          HaqPalette.of(context),
          on: value,
          place: Directionality.of(context) == TextDirection.ltr
              ? place
              : 1 - place,
        ),
      ),
    ),
  );
}

class _SwitchPainter extends CustomPainter {
  const _SwitchPainter(this.palette, {required this.on, required this.place});
  final HaqPalette palette;
  final bool on;

  /// Of the ball, from 0, left, to 1, right.
  final double place;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(17),
    );
    canvas
      ..drawRRect(
        track,
        Paint()..color = on ? palette.chosen : palette.switchOff,
      )
      ..save()
      ..clipRRect(track);
    paintSunk(
      canvas,
      track,
      palette.shade.withValues(alpha: .4),
      from: 2,
      soft: 5,
    );
    canvas.restore();
    paintBall(
      canvas,
      Offset(17 + 24 * place, 17),
      14,
      on ? HaqBrass.ball : HaqBrass.whiteBall,
    );
  }

  @override
  bool shouldRepaint(_SwitchPainter old) =>
      old.palette != palette || old.on != on || old.place != place;
}

/// A text with something at its end or start that shows what is chosen. The
/// whole row can be tapped.
class _TapRow extends StatelessWidget {
  const _TapRow({
    required this.onTap,
    required this.label,
    required this.detail,
    this.before,
    this.end,
    this.after,
    this.link = false,
  });
  final VoidCallback? onTap;
  final String label;
  final String? detail;
  final bool link;
  final Widget? before;

  /// Beside the text, or below it where that would break a word in two.
  final Widget? end;
  final Widget? after;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: texts.bodyLarge!.copyWith(
            color: link ? HaqPalette.of(context).green : null,
            fontWeight: link
                ? FontWeight.w600
                : after == null
                ? FontWeight.w400
                : FontWeight.w500,
          ),
        ),
        if (detail case final detail?)
          Text(
            detail,
            style: texts.bodySmall!.copyWith(
              color: HaqPalette.of(context).mute,
            ),
          ),
      ],
    );
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              ?before,
              Expanded(
                child: Padding(
                  // Room above and below a text of several lines.
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: switch (end) {
                    final end? => BesideOrBelow(gap: 8, start: words, end: end),
                    null => words,
                  },
                ),
              ),
              ?after,
            ],
          ),
        ),
      ),
    );
  }
}

/// A label with a switch at its end.
class HaqSwitchRow extends StatelessWidget {
  const HaqSwitchRow({
    super.key,
    required this.label,
    this.detail,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String? detail;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      enabled: onChanged != null,
      child: _TapRow(
        onTap: switch (onChanged) {
          final change? => () => change(!value),
          null => null,
        },
        label: label,
        detail: detail,
        after: Padding(
          padding: const EdgeInsetsDirectional.only(start: 16),
          child: HaqSwitch(value: value, enabled: onChanged != null),
        ),
      ),
    ),
  );
}

/// A pressed-in box with a gold tick, or a round one where only one of several
/// can be chosen.
class HaqCheck extends StatelessWidget {
  const HaqCheck({
    super.key,
    required this.value,
    this.round = false,
    this.enabled = true,
  });
  final bool value;
  final bool round;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: enabled ? 1 : .5,
    child: CustomPaint(
      size: const Size(28, 28),
      painter: _CheckPainter(HaqPalette.of(context), value, round),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter(this.palette, this.on, this.round);
  final HaqPalette palette;
  final bool on;
  final bool round;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(round ? 14 : 9),
    );
    canvas
      ..drawRRect(box, Paint()..color = on ? palette.chosen : palette.well)
      ..save()
      ..clipRRect(box);
    paintSunk(
      canvas,
      box,
      on
          ? Colors.black.withValues(alpha: .4)
          : palette.shade.withValues(alpha: .25),
      from: 2,
      soft: 4,
    );
    canvas.restore();
    if (on) {
      canvas.drawPath(
        Path()
          ..moveTo(8.4, 14.6)
          ..lineTo(12.2, 18.4)
          ..lineTo(19.6, 10.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = HaqPalette.goldLetters,
      );
    } else {
      canvas.drawRRect(
        box.deflate(.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = palette.edge,
      );
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.palette != palette || old.on != on || old.round != round;
}

/// A check box, or one of several choices, with its text.
class HaqCheckRow extends StatelessWidget {
  const HaqCheckRow({
    super.key,
    required this.label,
    this.detail,
    required this.value,
    required this.onChanged,
    this.round = false,
  });

  final String label;
  final String? detail;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Only one of several can be chosen.
  final bool round;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      checked: value,
      enabled: onChanged != null,
      inMutuallyExclusiveGroup: round ? true : null,
      child: _TapRow(
        onTap: switch (onChanged) {
          final change? => () => change(!value),
          null => null,
        },
        label: label,
        detail: detail,
        before: Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: HaqCheck(
            value: value,
            round: round,
            enabled: onChanged != null,
          ),
        ),
      ),
    ),
  );
}

/// A row that opens another page.
class HaqLinkRow extends StatelessWidget {
  const HaqLinkRow({
    super.key,
    this.icon,
    required this.label,
    this.detail,
    this.end,
    this.green = false,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final String? detail;

  /// Whether the [label] looks like a link in a text.
  final bool green;

  /// Before the arrow.
  final Widget? end;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    // One button for screen readers, with only its own text.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: _TapRow(
          onTap: onTap,
          label: label,
          detail: detail,
          link: green,
          before: switch (icon) {
            final icon? => Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Icon(icon, size: 22, color: p.green),
            ),
            null => null,
          },
          end: end,
          after: Padding(
            padding: const EdgeInsetsDirectional.only(start: 4),
            child: Icon(HaqIcons.forward, size: 20, color: p.mute),
          ),
        ),
      ),
    );
  }
}

/// For a field with one line of words: how many lines it gets when what is
/// typed is longer, and that Enter adds none. It could not be read behind the
/// end of the field. Such a field also needs a `keyboardType`.
const longestTyped = 4;
final noLineBreak = FilteringTextInputFormatter.singleLineFormatter;

/// A field with its label above it.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => SeenWhileTyping(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium!
                .copyWith(color: HaqPalette.of(context).mute),
          ),
        ),
        const SizedBox(height: 6),
        // A piece of its own, so that a screen reader does not read the words
        // around it as a part of the field.
        Semantics(container: true, label: label, child: child),
      ],
    ),
  );
}

/// What is wrong with a choice. A field says it itself.
class FieldMistake extends StatelessWidget {
  const FieldMistake(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall!.merge(
        theme.inputDecorationTheme.errorStyle,
      ),
    );
  }
}

/// Whether everything in [form] can be sent. If not, its first mistake comes in
/// sight.
bool checkForm(GlobalKey<FormState> form) {
  if (form.currentState!.validate()) return true;
  unawaited(showFirstMistake(form.currentContext!));
  return false;
}

/// Brings the first field of [form] that says what is wrong with it in sight,
/// with its name. It can be far above the button that was pressed, which then
/// seems to do nothing.
Future<void> showFirstMistake(BuildContext form) async {
  // The place of a field that is far away is sure only when it is near.
  for (final far in [true, false]) {
    // The fields say it from the next frame on.
    await WidgetsBinding.instance.endOfFrame;
    if (!form.mounted) return;
    final field = _firstMistake(form);
    final box = field?.findRenderObject();
    if (field == null || box is! RenderBox || !box.attached) return;
    final page = Scrollable.maybeOf(field)?.position;
    if (page == null) return;
    final area = Rect.fromLTRB(
      0,
      -12 - MediaQuery.paddingOf(form).top,
      box.size.width,
      box.size.height + 12,
    );
    final window = RenderAbstractViewport.of(box);
    final top = window.getOffsetToReveal(box, 0, rect: area).offset;
    final end = window.getOffsetToReveal(box, 1, rect: area).offset;
    final to = (end > top ? top : clampDouble(page.pixels, end, top)).clamp(
      page.minScrollExtent,
      page.maxScrollExtent,
    );
    if (!far || MediaQuery.disableAnimationsOf(form)) {
      page.jumpTo(to);
    } else {
      await page.animateTo(
        to,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }
}

BuildContext? _firstMistake(BuildContext form) {
  BuildContext? field;
  void look(Element element) {
    if (field != null) return;
    final wrong = switch (element.widget) {
      InputDecorator(:final decoration) => decoration.errorText != null,
      FieldMistake() => true,
      _ => false,
    };
    if (!wrong) return element.visitChildren(look);
    field = element;
    element.visitAncestorElements((above) {
      if (above.widget is LabeledField) field = above;
      return above != form && above.widget is! LabeledField;
    });
  }

  form.visitChildElements(look);
  return field;
}

/// Keeps all of [child] above the keyboard while somebody types in it: a whole
/// field with its name, also with the button that belongs to it. Flutter alone
/// shows only the line with the cursor.
class SeenWhileTyping extends StatefulWidget {
  const SeenWhileTyping({super.key, required this.child});
  final Widget child;

  @override
  State<SeenWhileTyping> createState() => _SeenWhileTypingState();
}

class _SeenWhileTypingState extends State<SeenWhileTyping>
    with WidgetsBindingObserver {
  bool _typing = false;
  Timer? _again;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _again?.cancel();
    super.dispose();
  }

  /// The keyboard comes up in steps, and the page gets lower with each.
  @override
  void didChangeMetrics() => _show();

  void _show() {
    _again?.cancel();
    if (!_typing) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _bringUp());
    // A dialog needs a moment to make room for the keyboard.
    _again = Timer(const Duration(milliseconds: 150), _bringUp);
  }

  void _bringUp() {
    if (!mounted || !_typing) return;
    final page = Scrollable.maybeOf(context)?.position;
    if (page == null || !page.hasViewportDimension) return;
    final room = page.viewportDimension - MediaQuery.paddingOf(context).top;
    // Where there is no room for all of it, the field alone.
    for (final part in [context, _field()]) {
      if (part?.findRenderObject() case final RenderBox box) {
        final area = (Offset.zero & box.size).inflate(8);
        if (area.height <= room) return box.showOnScreen(rect: area);
      }
    }
    // With less than that, the line with the cursor.
    final typed = FocusManager.instance.primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>();
    typed?.bringIntoView(typed.textEditingValue.selection.extent);
  }

  /// The field in which somebody types.
  BuildContext? _field() {
    BuildContext? field;
    FocusManager.instance.primaryFocus?.context?.visitAncestorElements((above) {
      if (above.widget is! TextField) return true;
      field = above;
      return false;
    });
    return field;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onFocusChange: (typing) {
      _typing = typing;
      _show();
    },
    child: widget.child,
  );
}

/// What a screen can do besides what the design shows, behind three dots.
class HaqMenu extends StatefulWidget {
  const HaqMenu(this.items, {super.key});
  final List<HaqMenuItem> items;

  @override
  State<HaqMenu> createState() => _HaqMenuState();
}

class _HaqMenuState extends State<HaqMenu> {
  bool _open = false;
  RelativeRect? _place;

  /// Where the button is, each time the window changes. When the phone is
  /// turned, the button can be out of sight: that part of the page has no place
  /// on the screen then, and the menu stays near the last one. Material's own
  /// menu button would leave the screen black.
  RelativeRect _beside(BuildContext _, BoxConstraints window) {
    final button = mounted ? context.findRenderObject() : null;
    final screen = mounted
        ? Navigator.of(context).overlay?.context.findRenderObject()
        : null;
    if (button is RenderBox && button.attached && screen is RenderBox) {
      final place = MatrixUtils.transformRect(
        button.getTransformTo(screen),
        Offset.zero & button.size,
      );
      if (place.isFinite) {
        _place = RelativeRect.fromRect(place, Offset.zero & screen.size);
      }
    }
    return _place ?? RelativeRect.fromSize(Rect.zero, window.biggest);
  }

  Future<void> _show() async {
    final p = HaqPalette.of(context);
    setState(() => _open = true);
    final chosen = await showMenu<HaqMenuItem>(
      context: context,
      positionBuilder: _beside,
      items: [
        for (final item in widget.items)
          PopupMenuItem(
            value: item,
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 22,
                  color: item.danger ? p.redText : p.green,
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    item.label,
                    style: Theme.of(context).textTheme.bodyLarge!
                        .copyWith(color: item.danger ? p.redText : p.ink),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    if (!mounted) return;
    setState(() => _open = false);
    chosen?.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final field = OnField.of(context);
    return IconButton(
      // On the paper the dots stand at the edge of the text.
      padding: field == null ? EdgeInsets.zero : const EdgeInsets.all(8),
      style: field == null
          ? const ButtonStyle(
              alignment: AlignmentDirectional.topEnd,
              minimumSize: WidgetStatePropertyAll(Size(48, 48)),
            )
          : null,
      tooltip: Localizations.localeOf(context).languageCode == 'ur'
          ? 'مزید'
          : 'More',
      icon: Semantics(
        expanded: _open,
        child: Icon(HaqIcons.dots, size: 24, color: field?.ink(p) ?? p.mute),
      ),
      onPressed: _show,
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
