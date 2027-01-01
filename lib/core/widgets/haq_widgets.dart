import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n_context.dart';
import '../theme/app_theme.dart';

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Runs a user action and reports any failure. Returns whether it succeeded.
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (error) {
    if (context.mounted) showMessage(context, context.errorText(error));
    return false;
  }
}

/// Page frame used by every screen: white header, optional sub-header, and a
/// scrolling column limited to a readable width.
class HaqScaffold extends StatelessWidget {
  const HaqScaffold({
    required this.children,
    this.title,
    this.titleWidget,
    this.actions = const [],
    this.subHeader,
    this.onRefresh,
    this.bottom,
    this.urgent = false,
    this.closable = false,
    this.scene,
    this.centered = false,
    super.key,
  });

  /// Places short content in the middle of the page.
  final bool centered;

  /// Peshawar picture behind the header of a main page.
  final HeaderScene? scene;
  final String? title;
  final Widget? titleWidget;
  final List<Widget> actions;
  final Widget? subHeader;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final Widget? bottom;
  final bool urgent;

  /// Shows a close button at the end in place of the back arrow.
  final bool closable;

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    // Asks about this page only. The router would also count a page on top.
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    Widget list = centered
        ? CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: children,
                  ),
                ),
              ),
            ],
          )
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: children.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) => children[index],
          );
    if (onRefresh case final refresh?) {
      list = RefreshIndicator(onRefresh: refresh, child: list);
    }
    return SystemBars(
      darkTop: true,
      child: Scaffold(
        body: Column(
          children: [
            _Header(
              urgent: urgent,
              scene: scene,
              child: Material(
                type: MaterialType.transparency,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      canPop && !closable ? 4 : 16,
                      6,
                      12,
                      subHeader == null ? 6 : 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            children: [
                              if (canPop && !closable)
                                BackButton(color: Colors.white),
                              Expanded(
                                child: Semantics(
                                  header: true,
                                  child:
                                      titleWidget ??
                                      Text(
                                        title ?? '',
                                        style: context.text.titleLarge
                                            ?.copyWith(color: Colors.white),
                                      ),
                                ),
                              ),
                              ...actions,
                              if (canPop && closable) const CloseButton(),
                            ],
                          ),
                        ),
                        ?subHeader,
                        if (scene != null && subHeader == null)
                          const SizedBox(height: 74),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: list,
                ),
              ),
            ),
            if (bottom case final bar?)
              Material(
                color: c.card,
                child: SafeArea(
                  top: false,
                  child: Padding(padding: const EdgeInsets.all(14), child: bar),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum HeaderScene {
  islamia('assets/images/islamia.webp'),
  khyber('assets/images/khyber.webp');

  const HeaderScene(this.asset);

  final String asset;
}

/// Dark page header with an embroidered lower edge. Everything inside uses
/// the dark colours, so it stays readable in both themes.
class _Header extends StatelessWidget {
  const _Header({required this.urgent, required this.child, this.scene});

  final bool urgent;
  final HeaderScene? scene;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ground = urgent ? HaqColors.urgent : HaqColors.night;
    final start = Directionality.of(context) == TextDirection.ltr ? -1.0 : 1.0;
    final theme = AppTheme.build(Brightness.dark, urdu: context.isUrdu);
    return Theme(
      data: scene == null
          ? theme
          : theme.copyWith(
              // Keeps icons clear of the picture behind them.
              iconButtonTheme: IconButtonThemeData(
                style: IconButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: HaqColors.night.withValues(alpha: 0.7),
                ),
              ),
            ),
      child: ColoredBox(
        color: ground,
        child: Column(
          children: [
            Stack(
              children: [
                if (scene case final scene?) ...[
                  Positioned.fill(
                    child: Image.asset(
                      scene.asset,
                      fit: BoxFit.cover,
                      // Keeps the landmark clear of the title.
                      alignment: Alignment(start * 0.75, 0.9),
                      excludeFromSemantics: true,
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(start, -1),
                          end: Alignment(-start, 0.6),
                          colors: [
                            ground,
                            ground.withValues(alpha: 0.72),
                            ground.withValues(alpha: 0),
                          ],
                          stops: const [0, 0.35, 0.75],
                        ),
                      ),
                    ),
                  ),
                ],
                child,
              ],
            ),
            SwatiBorder(urgent: urgent),
          ],
        ),
      ),
    );
  }
}

/// A strip of Swati embroidery: stepped diamonds between gold threads.
class SwatiBorder extends StatelessWidget {
  const SwatiBorder({this.urgent = false, super.key});

  /// Plain white and gold stitches, for the red emergency header.
  final bool urgent;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: const Size(double.infinity, 14),
      painter: _SwatiPainter(urgent),
    ),
  );
}

class _SwatiPainter extends CustomPainter {
  const _SwatiPainter(this.urgent);

  static const _rows = ['m..r..m', '..mmm..', '.mmwmm.', '..mmm..', 'm..r..m'];

  final bool urgent;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 2.0;
    Paint fill(Color color) => Paint()..color = color;
    final threads = {
      'm': fill(urgent ? const Color(0xFFFFE3DC) : HaqColors.magenta),
      'r': fill(urgent ? HaqColors.brass : HaqColors.thread),
      'w': fill(urgent ? HaqColors.urgent : const Color(0xFFFFF0CF)),
    };
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(
        Offset.zero & size,
        fill(urgent ? const Color(0xFF8E1B14) : HaqColors.night),
      )
      ..drawRect(Rect.fromLTWH(0, 0, size.width, 1.2), fill(HaqColors.brass))
      ..drawRect(
        Rect.fromLTWH(0, size.height - 1.2, size.width, 1.2),
        fill(HaqColors.brass),
      );
    final width = _rows.first.length * cell;
    for (var x = (size.width % width) / 2 - width; x < size.width; x += width) {
      for (final (j, row) in _rows.indexed) {
        for (var i = 0; i < row.length; i++) {
          if (threads[row[i]] case final paint?) {
            canvas.drawRect(
              Rect.fromLTWH(x + i * cell, 2 + j * cell, cell - 0.3, cell - 0.3),
              paint,
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SwatiPainter oldDelegate) => oldDelegate.urgent != urgent;
}

/// Keeps status and navigation bar icons readable on the current page.
class SystemBars extends StatelessWidget {
  const SystemBars({required this.child, this.darkTop = false, super.key});

  final Widget child;
  final bool darkTop;

  @override
  Widget build(BuildContext context) {
    final night = Theme.of(context).brightness == Brightness.dark;
    final base = darkTop || night
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: base.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: context.haq.card,
        // Without this Android lays a grey film over the button area.
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: night
            ? Brightness.light
            : Brightness.dark,
      ),
      child: child,
    );
  }
}

class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key});

  @override
  Widget build(BuildContext context) {
    final style = context.text.titleLarge;
    final name = context.isUrdu
        ? Text(context.l10n.appTitle, style: style)
        : _latin(context, style);
    return name;
  }

  Widget _latin(BuildContext context, TextStyle? style) {
    return Text.rich(
      TextSpan(
        text: 'Haq',
        children: [
          TextSpan(
            text: 'Sathi',
            style: TextStyle(color: context.haq.accent),
          ),
        ],
      ),
      style: style,
      semanticsLabel: context.l10n.appTitle,
    );
  }
}

/// A rounded square holding one icon.
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    this.size = 40,
    this.background,
    this.foreground,
    super.key,
  });

  final IconData icon;
  final double size;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: background ?? context.haq.mint,
      borderRadius: BorderRadius.circular(size * 0.32),
    ),
    child: Icon(
      icon,
      size: size * 0.52,
      color: foreground ?? context.haq.onMint,
    ),
  );
}

/// Shrinks slightly the moment a finger lands, and lets go with it.
class PressScale extends StatefulWidget {
  const PressScale({required this.child, this.enabled = true, super.key});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.975 : 1,
        duration: Duration(milliseconds: _down ? 90 : 220),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class HaqCard extends StatelessWidget {
  const HaqCard({
    required this.child,
    this.onTap,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(13),
    super.key,
  });

  /// A card whose children are stacked with even spacing.
  HaqCard.column({
    required List<Widget> children,
    String? title,
    this.onTap,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(13),
    super.key,
  }) : child = _CardColumn(title: title, children: children);

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    final card = Material(
      color: color ?? c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor ?? c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: double.infinity,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    return PressScale(
      enabled: onTap != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D0F281E),
              offset: Offset(0, 1),
              blurRadius: 2,
            ),
          ],
        ),
        child: card,
      ),
    );
  }
}

class _CardColumn extends StatelessWidget {
  const _CardColumn({required this.children, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      if (title case final value?)
        Row(
          spacing: 8,
          children: [
            Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: HaqColors.brass,
                  border: Border.all(color: HaqColors.magenta, width: 2),
                ),
              ),
            ),
            Expanded(child: Text(value, style: context.text.titleSmall)),
          ],
        ),
      ...children,
    ],
  );
}

enum PillTone { mint, gold, urgent, solid, outline, onUrgent }

class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    this.tone = PillTone.mint,
    this.round = false,
    super.key,
  });

  final String label;

  /// Fully rounded ends, used in page headers.
  final bool round;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    final (background, foreground) = switch (tone) {
      PillTone.mint => (c.mint, c.onMint),
      PillTone.gold => (c.goldLight, c.onGold),
      PillTone.urgent => (c.urgentBackground, c.urgentInk),
      PillTone.solid => (HaqColors.green, Colors.white),
      PillTone.outline => (c.card, c.ink),
      PillTone.onUrgent => (const Color(0x33FFFFFF), Colors.white),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(round ? 99 : 8),
        border: tone == PillTone.outline ? Border.all(color: c.line) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(
          label,
          style: context.text.labelSmall?.copyWith(color: foreground),
        ),
      ),
    );
  }
}

/// A pill that acts as a header button, with a full-size touch area.
class PillButton extends StatelessWidget {
  const PillButton(
    this.label, {
    required this.onTap,
    this.icon,
    this.tone = PillTone.mint,
    super.key,
  });

  final String label;
  final IconData? icon;
  final PillTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final solid = tone == PillTone.solid;
    final foreground = solid ? Colors.white : context.haq.onMint;
    return Semantics(
      button: true,
      child: PressScale(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Center(
              widthFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: solid ? HaqColors.green : context.haq.mint,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      if (icon != null) Icon(icon, size: 14, color: foreground),
                      Text(
                        label,
                        style: context.text.labelMedium?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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

class PillWrap extends StatelessWidget {
  const PillWrap(this.labels, {this.tone = PillTone.mint, super.key});

  final Iterable<String> labels;
  final PillTone tone;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [for (final label in labels) Pill(label, tone: tone)],
  );
}

/// The soft green information box.
class InfoNote extends StatelessWidget {
  const InfoNote(this.message, {this.warning = false, super.key});

  final String message;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warning ? c.warningBackground : c.mint,
        borderRadius: BorderRadius.circular(12),
        border: warning
            ? Border.all(color: c.gold.withValues(alpha: 0.35))
            : null,
      ),
      child: Text(
        message,
        style: context.text.bodySmall?.copyWith(
          color: warning ? c.warningInk : c.onMint,
        ),
      ),
    );
  }
}

enum ActionTone { primary, soft, outline, danger, dangerSoft }

/// A button that shows progress, blocks duplicate taps and reports failures.
class ActionButton extends StatefulWidget {
  const ActionButton(
    this.label, {
    required this.onPressed,
    this.tone = ActionTone.primary,
    this.icon,
    this.expand = true,
    super.key,
  });

  final String label;
  final Future<void> Function()? onPressed;
  final ActionTone tone;
  final IconData? icon;
  final bool expand;

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;

  Future<void> _press() async {
    if (_busy) return;
    setState(() => _busy = true);
    await runAction(context, widget.onPressed!);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    final onPressed = widget.onPressed == null || _busy ? null : _press;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        if (_busy)
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (widget.icon case final icon?)
          Icon(icon, size: 18),
        Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
      ],
    );
    final button = widget.tone == ActionTone.outline
        ? OutlinedButton(onPressed: onPressed, child: child)
        : FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: switch (widget.tone) {
                ActionTone.soft => c.mint,
                ActionTone.danger => HaqColors.urgent,
                ActionTone.dangerSoft => c.urgentBackground,
                _ => HaqColors.brass,
              },
              foregroundColor: switch (widget.tone) {
                ActionTone.soft => c.onMint,
                ActionTone.dangerSoft => c.urgentInk,
                ActionTone.danger => Colors.white,
                _ => HaqColors.night,
              },
            ),
            child: child,
          );
    return PressScale(
      enabled: onPressed != null,
      child: widget.expand
          ? SizedBox(width: double.infinity, child: button)
          : button,
    );
  }
}

class LabeledField extends StatefulWidget {
  const LabeledField({
    required this.label,
    required this.controller,
    this.hint,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.obscure = false,
    this.enabled = true,
    this.validator,
    this.autofillHints,
    this.ltr = false,
    this.icon,
    this.showLabel = true,
    super.key,
  });

  final String label;

  /// Leading icon. The label then sits in the field and floats while typing.
  final IconData? icon;

  /// When false the label is read aloud but not drawn.
  final bool showLabel;
  final TextEditingController controller;
  final String? hint;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final bool obscure;
  final bool enabled;
  final String? Function(String value)? validator;
  final Iterable<String>? autofillHints;

  /// Phone numbers, emails and license numbers stay left-to-right in Urdu.
  final bool ltr;

  @override
  State<LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<LabeledField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final inside = widget.icon != null;
    final c = context.haq;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        if (!inside && widget.showLabel) FieldLabel(widget.label),
        Semantics(
          label: inside ? null : widget.label,
          child: TextFormField(
            controller: widget.controller,
            minLines: math.min(widget.maxLines, 3),
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            keyboardType: widget.keyboardType,
            obscureText: widget.obscure && _hidden,
            autocorrect: !widget.ltr && !widget.obscure,
            enabled: widget.enabled,
            autofillHints: widget.autofillHints,
            textDirection: widget.ltr ? TextDirection.ltr : null,
            style: context.text.bodyMedium,
            decoration: InputDecoration(
              labelText: inside ? widget.label : null,
              hintText: widget.hint,
              counterText: '',
              prefixIcon: inside
                  ? Icon(widget.icon, size: 20, color: c.accent)
                  : null,
              suffixIcon: widget.obscure
                  ? IconButton(
                      tooltip: _hidden
                          ? context.l10n.showPassword
                          : context.l10n.hidePassword,
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(
                        _hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                        size: 18,
                        color: c.mute,
                      ),
                    )
                  : null,
            ),
            validator: (value) => widget.validator?.call((value ?? '').trim()),
          ),
        ),
      ],
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: context.text.labelMedium?.copyWith(color: context.haq.mute),
  );
}

/// Chips for choosing one or several values.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.tabs = false,
    super.key,
  });

  /// Tabs fill solid green when selected; form choices turn mint.
  final bool tabs;
  final Map<T, String> options;
  final Set<T> selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.haq;
    final fill = tabs ? HaqColors.green : c.mint;
    return Wrap(
      spacing: 6,
      runSpacing: 0,
      children: [
        for (final MapEntry(key: value, value: label) in options.entries)
          ChoiceChip(
            label: Text(label),
            labelStyle: context.text.labelMedium?.copyWith(
              color: !selected.contains(value)
                  ? c.ink
                  : (tabs ? Colors.white : c.onMint),
              fontWeight: selected.contains(value) ? FontWeight.w700 : null,
            ),
            selected: selected.contains(value),
            showCheckmark: false,
            selectedColor: fill,
            visualDensity: VisualDensity.compact,
            backgroundColor: c.card,
            side: BorderSide(color: selected.contains(value) ? fill : c.line),
            shape: const StadiumBorder(),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => onSelected(value),
          ),
      ],
    );
  }
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final change = onChanged == null
        ? null
        : (bool value) {
            HapticFeedback.selectionClick();
            onChanged!(value);
          };
    return MergeSemantics(
      child: InkWell(
        onTap: change == null ? null : () => change(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.text.labelMedium),
                    if (subtitle case final text?)
                      Text(text, style: context.text.bodySmall),
                  ],
                ),
              ),
              SizedBox(
                height: 30,
                child: FittedBox(
                  child: Switch(value: value, onChanged: change),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProgressLine extends StatelessWidget {
  const ProgressLine(this.fraction, {super.key});

  final double fraction;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: fraction.isFinite ? fraction.clamp(0, 1).toDouble() : 0,
        minHeight: 7,
        color: context.haq.accent,
        backgroundColor: context.haq.mint,
      ),
    ),
  );
}

class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      Expanded(child: Text(label, style: context.text.bodySmall)),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: context.text.labelMedium,
        ),
      ),
    ],
  );
}

class BulletList extends StatelessWidget {
  const BulletList(this.items, {this.marker = '•', super.key});

  final Iterable<String> items;
  final String marker;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 6,
    children: [
      for (final item in items)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            ExcludeSemantics(
              child: Text(marker, style: TextStyle(color: context.haq.accent)),
            ),
            Expanded(child: Text(item)),
          ],
        ),
    ],
  );
}

class StatTile extends StatelessWidget {
  const StatTile(
    this.label,
    this.value, {
    this.color,
    this.centered = false,
    super.key,
  });

  /// Value first and centred, as on profiles.
  final bool centered;

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => HaqCard(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      verticalDirection: centered
          ? VerticalDirection.up
          : VerticalDirection.down,
      spacing: 2,
      children: [
        Text(label, style: context.text.bodySmall),
        Text(value, style: context.text.titleMedium?.copyWith(color: color)),
      ],
    ),
  );
}

/// Lays tiles out in equal columns, fewer of them when text is enlarged.
class TileGrid extends StatelessWidget {
  const TileGrid({required this.children, this.columns = 2, super.key});

  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(10) > 14;
    final perRow = large ? 1 : columns;
    return Column(
      spacing: 10,
      children: [
        for (var i = 0; i < children.length; i += perRow)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                for (var j = i; j < i + perRow; j++)
                  Expanded(
                    child: j < children.length
                        ? children[j]
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.name, {this.size = 50, super.key});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HaqColors.green,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Text(
        initialsOf(name),
        textScaler: TextScaler.noScaling,
        style: context.text.titleMedium?.copyWith(
          color: Colors.white,
          height: 1.2,
        ),
      ),
    ),
  );
}

String initialsOf(String name) {
  final words = name
      .replaceFirst(RegExp(r'^adv\.?\s+', caseSensitive: false), '')
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  final picked = words.length == 1 ? [words.first] : [words.first, words.last];
  return picked
      .map((word) => String.fromCharCode(word.runes.first))
      .join()
      .toUpperCase();
}

class MessageState extends StatelessWidget {
  const MessageState({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 8),
    child: Column(
      spacing: 10,
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: context.haq.mint,
          child: Icon(icon, color: context.haq.onMint, size: 28),
        ),
        Text(
          title,
          style: context.text.titleMedium,
          textAlign: TextAlign.center,
        ),
        if (message case final text?)
          Text(
            text,
            style: context.text.bodySmall,
            textAlign: TextAlign.center,
          ),
        ?action,
      ],
    ),
  );
}

class ErrorState extends StatelessWidget {
  const ErrorState(this.error, {required this.onRetry, super.key});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => MessageState(
    icon: LucideIcons.cloudOff,
    title: context.l10n.errorTitle,
    message: context.errorText(error),
    action: OutlinedButton(onPressed: onRetry, child: Text(context.l10n.retry)),
  );
}

class SkeletonCards extends StatelessWidget {
  const SkeletonCards({this.label, this.count = 3, super.key});

  final String? label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = context.haq.line;
    Widget bar(double width) => Container(
      width: width,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
    );
    return Semantics(
      label: label ?? context.l10n.loading,
      liveRegion: true,
      child: Column(
        spacing: 12,
        children: [
          if (label case final text?)
            Text(text, style: context.text.labelMedium),
          for (var i = 0; i < count; i++)
            HaqCard(
              child: Row(
                spacing: 12,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [bar(150), bar(100)],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Loading, error-with-retry, or data. Keeps old data visible on refresh.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.builder,
    required this.onRetry,
    this.loadingLabel,
    super.key,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) => switch (value) {
    AsyncValue(hasValue: true, :final value) => builder(value as T),
    AsyncValue(:final error?) => ErrorState(error, onRetry: onRetry),
    _ => SkeletonCards(label: loadingLabel),
  };
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool danger = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: context.text.titleMedium),
      content: SingleChildScrollView(child: Text(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: danger ? HaqColors.urgent : HaqColors.green,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Asks for a required line of text, such as a reason. Null when cancelled.
Future<String?> promptDialog(
  BuildContext context, {
  required String title,
  required String label,
  required String confirmLabel,
  String? message,
  bool danger = false,
}) async {
  final controller = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: context.text.titleMedium),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            if (message != null) Text(message),
            LabeledField(
              label: label,
              controller: controller,
              maxLines: 4,
              maxLength: 1000,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) => FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: danger ? HaqColors.urgent : HaqColors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: value.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, value.text.trim()),
            child: Text(confirmLabel),
          ),
        ),
      ],
    ),
  );
  // The closing animation still reads the controller for a few frames.
  Future<void>.delayed(const Duration(seconds: 1), controller.dispose);
  return result;
}
