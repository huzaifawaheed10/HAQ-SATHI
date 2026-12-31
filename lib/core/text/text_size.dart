import 'package:material_ui/material_ui.dart';

/// How wide [text] would be with the letters of [context]: in one line, and its
/// longest word.
({double line, double word}) textSize(
  BuildContext context,
  String text,
  TextStyle style,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  final size = (
    line: painter.maxIntrinsicWidth.ceilToDouble(),
    word: painter.minIntrinsicWidth.ceilToDouble(),
  );
  painter.dispose();
  return size;
}
