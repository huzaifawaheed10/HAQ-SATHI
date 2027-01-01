import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'haq_palette.dart';

/// What a button is for.
enum KeyKind {
  /// Green, 5 dp thick. One on a page.
  main,

  /// White, or dark green-grey in dark mode, 4 dp thick.
  quiet,

  /// Red, only for emergencies and for suspending.
  danger,

  /// Light red, for deleting and rejecting.
  quietDanger,
}

/// How large a button is.
enum KeySize {
  large(56, 17, 17),
  normal(52, 17, 16.5),
  medium(46, 14, 15.5),
  small(42, 13, 14.5),
  tiny(38, 13, 14);

  const KeySize(this.height, this.corner, this.text);
  final double height;
  final double corner;
  final double text;
}

/// How long a button takes to go down.
const keyPress = Duration(milliseconds: 90);

/// The look of a button of [kind], for its `style`. The theme uses it for every
/// [FilledButton] (main) and [OutlinedButton] (quiet) without a style.
ButtonStyle haqKey(
  BuildContext context, {
  KeyKind kind = KeyKind.main,
  KeySize size = KeySize.normal,
  double? corner,
  EdgeInsetsGeometry? padding,
}) {
  final p = HaqPalette.of(context);
  return _style(
    KeyLook.of(p, kind),
    KeyLook.off(p),
    size,
    corner: corner,
  ).copyWith(
    padding: padding == null ? null : WidgetStatePropertyAll(padding),
    textStyle: _letters(context, size),
  );
}

/// The look of one of several things to choose from. The chosen one is pushed
/// in. [onField] is for one in the coloured field at the top of a page.
ButtonStyle choiceKey(
  BuildContext context, {
  required bool chosen,
  bool onField = false,
  KeySize size = KeySize.small,
  EdgeInsetsGeometry? padding,
}) {
  final p = HaqPalette.of(context);
  return _style(
    chosen ? KeyLook.chosen(p, onField: onField) : KeyLook.of(p, KeyKind.quiet),
    KeyLook.off(p),
    size,
  ).copyWith(
    padding: padding == null ? null : WidgetStatePropertyAll(padding),
    textStyle: _letters(context, size),
  );
}

/// Urdu letters are smaller, so its texts are a little larger.
WidgetStatePropertyAll<TextStyle> _letters(BuildContext context, KeySize size) {
  final texts = Theme.of(context).textTheme.labelLarge!;
  return WidgetStatePropertyAll(
    texts.copyWith(fontSize: texts.fontSize! + size.text - KeySize.normal.text),
  );
}

/// [room] is what stays empty above and below the button.
ButtonStyle keyStyle(
  HaqPalette p,
  KeyKind kind,
  KeySize size, {
  double room = 0,
}) => _style(KeyLook.of(p, kind), KeyLook.off(p), size, room: room);

ButtonStyle _style(
  KeyLook look,
  KeyLook off,
  KeySize size, {
  double? corner,
  double room = 0,
}) {
  return ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(48, size.height + 2 * room)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 15)),
    iconSize: const WidgetStatePropertyAll(22),
    elevation: const WidgetStatePropertyAll(0),
    side: const WidgetStatePropertyAll(BorderSide.none),
    backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    splashFactory: NoSplash.splashFactory,
    animationDuration: keyPress,
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => (states.contains(WidgetState.disabled) ? off : look).ink,
    ),
    shape: WidgetStateProperty.resolveWith(
      (states) => KeyShape(
        states.contains(WidgetState.disabled) ? off : look,
        corner: corner ?? size.corner,
        down: states.contains(WidgetState.pressed) ? 1 : 0,
        focused: states.contains(WidgetState.focused),
        room: room,
      ),
    ),
    foregroundBuilder: (context, states, child) => _KeyLabel(
      down: states.contains(WidgetState.disabled)
          ? 0
          : look.low + (states.contains(WidgetState.pressed) ? look.depth : 0),
      child: child!,
    ),
  );
}

/// The label goes down with its button. It has room above and below for a
/// second line.
class _KeyLabel extends StatelessWidget {
  const _KeyLabel({required this.down, required this.child});
  final double down;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(end: down),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : keyPress,
    curve: Curves.fastOutSlowIn,
    builder: (_, value, child) =>
        Transform.translate(offset: Offset(0, value), child: child),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: DefaultTextStyle.merge(textAlign: TextAlign.center, child: child),
    ),
  );
}

/// The colours and the thickness of a key.
@immutable
class KeyLook {
  const KeyLook({
    required this.ink,
    required this.top,
    Color? bottom,
    this.edge = Colors.transparent,
    this.depth = 0,
    this.low = 0,
    this.light = Colors.transparent,
    this.line = Colors.transparent,
    this.shadow = Colors.transparent,
    this.sunk = 0,
  }) : bottom = bottom ?? top;

  factory KeyLook.of(HaqPalette p, KeyKind kind) => switch (kind) {
    KeyKind.main => const KeyLook(
      ink: Colors.white,
      top: Color(0xFF1E7256),
      bottom: Color(0xFF134E3A),
      edge: Color(0xFF092C20),
      depth: 5,
      light: Color(0x4DFFFFFF),
      shadow: Color(0x8C092C20),
    ),
    KeyKind.quiet => KeyLook(
      ink: p.keyInk,
      top: p.key1,
      bottom: p.key2,
      edge: p.keyEdge,
      depth: 4,
      line: p.keyLine,
      shadow: p.shade.withValues(alpha: .3),
    ),
    KeyKind.danger => const KeyLook(
      ink: Colors.white,
      top: Color(0xFFD23C31),
      bottom: Color(0xFFB3261E),
      edge: Color(0xFF74130D),
      depth: 5,
      light: Color(0x52FFFFFF),
      shadow: Color(0x8C74130D),
    ),
    KeyKind.quietDanger => KeyLook(
      ink: p.redText,
      top: p.quietRed1,
      bottom: p.quietRed2,
      edge: p.quietRedEdge,
      depth: 4,
      line: p.quietRedLine,
      shadow: const Color(0x4D74130D),
    ),
  };

  /// It cannot be pressed.
  factory KeyLook.off(HaqPalette p) =>
      KeyLook(ink: p.mute, top: p.off, sunk: .16);

  /// Chosen: dark green and pushed in. On the coloured field it also has a
  /// thin line of gold.
  factory KeyLook.chosen(HaqPalette p, {bool onField = false}) => KeyLook(
    ink: Colors.white,
    top: p.chosen,
    edge: p.chosenEdge,
    low: 3,
    line: onField ? const Color(0xFFD9B25C) : Colors.transparent,
    sunk: onField ? .5 : .45,
  );

  final Color ink;
  final Color top;
  final Color bottom;
  final Color edge;

  /// How thick it is, and how far it goes down.
  final double depth;

  /// How much lower it stands than the others, when it is pushed in.
  final double low;

  /// A thin light line along its upper edge.
  final Color light;

  /// A thin line all around it.
  final Color line;
  final Color shadow;

  /// How dark the shadow inside it is, for one that is pushed in.
  final double sunk;

  static KeyLook lerp(KeyLook a, KeyLook b, double t) => KeyLook(
    ink: Color.lerp(a.ink, b.ink, t)!,
    top: Color.lerp(a.top, b.top, t)!,
    bottom: Color.lerp(a.bottom, b.bottom, t)!,
    edge: Color.lerp(a.edge, b.edge, t)!,
    depth: a.depth + (b.depth - a.depth) * t,
    low: a.low + (b.low - a.low) * t,
    light: Color.lerp(a.light, b.light, t)!,
    line: Color.lerp(a.line, b.line, t)!,
    shadow: Color.lerp(a.shadow, b.shadow, t)!,
    sunk: a.sunk + (b.sunk - a.sunk) * t,
  );
}

/// Draws a key: its face, its edge below and its shadow. They reach over the
/// box of the button, as the shadow of a card does.
class KeyShape extends OutlinedBorder {
  const KeyShape(
    this.look, {
    required this.corner,
    this.down = 0,
    this.focused = false,
    this.room = 0,
  });

  final KeyLook look;
  final double corner;

  /// How much of the box stays empty above and below the key. It can be tapped
  /// there too.
  final double room;

  /// From 0, up, to 1, pressed.
  final double down;
  final bool focused;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final key = EdgeInsets.symmetric(vertical: room).deflateRect(rect);
    final box = RRect.fromRectAndRadius(
      key,
      Radius.circular(math.min(corner, key.shortestSide / 2)),
    );
    final up = 1 - down;
    if (look.depth > 0 && up > 0) {
      canvas
        ..drawRRect(
          box.deflate(8).shift(const Offset(0, 13)),
          Paint()
            ..color = look.shadow.withValues(alpha: look.shadow.a * up)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        )
        ..drawRRect(
          box.shift(Offset(0, look.depth)),
          Paint()..color = look.edge,
        );
    }
    final face = box.shift(Offset(0, look.low + look.depth * down));
    if (look.sunk > 0) {
      canvas.drawRRect(
        face.shift(const Offset(0, 1)),
        Paint()..color = look.edge,
      );
    }
    canvas.drawRRect(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [look.top, look.bottom],
        ).createShader(face.outerRect),
    );
    canvas
      ..save()
      ..clipRRect(face);
    if (look.light.a > 0) {
      canvas.drawDRRect(
        face.inflate(4),
        face.shift(const Offset(0, 1.5)),
        Paint()..color = look.light.withValues(alpha: look.light.a * up),
      );
    }
    paintSunk(
      canvas,
      face,
      Colors.black.withValues(alpha: math.max(look.sunk, .32 * down)),
    );
    canvas.restore();
    if (look.line.a > 0) {
      canvas.drawRRect(
        face.deflate(.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = look.line,
      );
    }
    if (focused) {
      canvas.drawRRect(
        box.inflate(4.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = HaqPalette.gold,
      );
    }
  }

  // Drawing goes over the box, so nothing may cut it off there.
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRect(rect.inflate(40));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(corner)));

  @override
  KeyShape copyWith({BorderSide? side}) => this;

  @override
  KeyShape scale(double t) => this;

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is KeyShape
      ? KeyShape(
          KeyLook.lerp(a.look, look, t),
          corner: corner,
          down: a.down + (down - a.down) * t,
          focused: focused,
          room: room,
        )
      : super.lerpFrom(a, t);

  @override
  bool operator ==(Object other) =>
      other is KeyShape &&
      other.look == look &&
      other.corner == corner &&
      other.down == down &&
      other.focused == focused &&
      other.room == room;

  @override
  int get hashCode => Object.hash(look, corner, down, focused, room);
}

/// The shadow inside something that is pushed in. The caller has cut the
/// drawing to [face]. Its soft edge is made of steps: a blur would have to be
/// calculated again for every picture while a list scrolls.
void paintSunk(
  Canvas canvas,
  RRect face,
  Color color, {
  double from = 3,
  double soft = 6,
}) {
  if (color.a == 0) return;
  const steps = 5;
  final paint = Paint()..color = color.withValues(alpha: color.a / steps);
  final outside = face.inflate(24);
  for (var i = 0; i < steps; i++) {
    canvas.drawDRRect(
      outside,
      face.shift(Offset(0, from)).deflate(soft * ((i + .5) / steps - .5)),
      paint,
    );
  }
}
