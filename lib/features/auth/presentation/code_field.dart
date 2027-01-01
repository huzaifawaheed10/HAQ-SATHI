import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/platform/phone_links.dart' show dialled;
import '../../../core/theme/haq_key.dart' show paintSunk;
import '../../../core/theme/haq_palette.dart';

/// Six boxes for the code of an SMS. For the keyboard, a screen reader and the
/// phone, which can fill it in from the message, they are one field.
class CodeField extends StatelessWidget {
  const CodeField({
    super.key,
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.sent,
    required this.enabled,
    required this.onChanged,
    this.onSubmitted,
  });

  static const length = 6;

  /// For screen readers. The page shows it above the boxes.
  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;

  /// Whether a code is on its way. The boxes are pale before.
  final bool sent;

  /// Not before a code was sent, and not while it is checked.
  final bool enabled;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: sent ? 1 : .5,
    // Digits are read from the left, also in Urdu.
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: ListenableBuilder(
              listenable: Listenable.merge([controller, focusNode]),
              builder: (context, _) => Row(
                spacing: 8,
                children: [
                  for (var i = 0; i < length; i++)
                    Expanded(
                      child: _Box(
                        digit: controller.text.characters.elementAtOrNull(i),
                        current:
                            focusNode.hasFocus && i == controller.text.length,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: Semantics(
              label: label,
              child: Opacity(
                opacity: 0,
                alwaysIncludeSemantics: true,
                child: TextField(
                  enableIMEPersonalizedLearning: false,
                  controller: controller,
                  focusNode: focusNode,
                  enabled: enabled,
                  expands: true,
                  maxLines: null,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  enableSuggestions: false,
                  showCursor: false,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [_CodeFormatter()],
                  // The whole boxes and the line below them stay above the
                  // keyboard.
                  scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
                  decoration: const InputDecoration.collapsed(hintText: ''),
                  onChanged: onChanged,
                  onSubmitted: (_) => onSubmitted?.call(),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Takes digits only, also Urdu ones, and no more than there are boxes.
final class _CodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = dialled(newValue.text).replaceAll('+', '');
    final code = digits.substring(0, math.min(digits.length, CodeField.length));
    return TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.digit, required this.current});
  final String? digit;

  /// The next digit goes here.
  final bool current;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return CustomPaint(
      painter: _BoxPainter(
        color: digit == null ? p.well : p.pill,
        shade: p.shade.withValues(alpha: digit == null ? .15 : .2),
        line: current
            ? HaqPalette.gold
            : digit == null
            ? p.edge
            : p.green,
        width: current ? 2.5 : 1.5,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Center(
          heightFactor: 1,
          child: Text(
            digit ?? '',
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 22,
              height: 26 / 22,
              fontWeight: FontWeight.w800,
              color: p.green,
            ),
          ),
        ),
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  const _BoxPainter({
    required this.color,
    required this.shade,
    required this.line,
    required this.width,
  });
  final Color color;
  final Color shade;
  final Color line;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(14),
    );
    canvas
      ..drawRRect(box, Paint()..color = color)
      ..save()
      ..clipRRect(box);
    paintSunk(canvas, box, shade, from: 2, soft: 4);
    canvas
      ..restore()
      ..drawRRect(
        box.deflate(width / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = line,
      );
  }

  @override
  bool shouldRepaint(_BoxPainter old) =>
      old.color != color ||
      old.shade != shade ||
      old.line != line ||
      old.width != width;
}
