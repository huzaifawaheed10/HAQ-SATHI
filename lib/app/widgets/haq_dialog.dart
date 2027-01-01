import 'package:material_ui/material_ui.dart';

import '../../core/theme/haq_key.dart';

/// A dialog of the design: its buttons are thick, the quiet one comes first.
class HaqDialog extends StatelessWidget {
  const HaqDialog({
    super.key,
    this.icon,
    this.title,
    this.content,
    this.contentPadding,
    this.insetPadding,
    this.scrollable = true,
    this.actions,
  });

  final Widget? icon;
  final Widget? title;
  final Widget? content;

  /// The room around the [content], where it is not the usual one.
  final EdgeInsets? contentPadding;
  final EdgeInsets? insetPadding;

  /// Large letters can need more than a short phone. A [content] that moves by
  /// itself does without it.
  final bool scrollable;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    ButtonStyle key(KeyKind kind) =>
        haqKey(context, kind: kind, size: KeySize.medium);
    final texts = Theme.of(context).textTheme;
    // Of the margins Flutter leaves only a third with large letters, and the
    // text would lie in the round corners. Here 16 dp stay.
    final large = (MediaQuery.textScalerOf(context).scale(14) / 14 - 1).clamp(
      0.0,
      1.0,
    );
    double side(double margin) =>
        (margin + (16 - margin) * large) / (1 - large * 2 / 3);
    final around = contentPadding ?? const EdgeInsets.fromLTRB(24, 16, 24, 24);
    return FilledButtonTheme(
      data: FilledButtonThemeData(style: key(KeyKind.main)),
      child: OutlinedButtonTheme(
        data: OutlinedButtonThemeData(style: key(KeyKind.quiet)),
        child: AlertDialog(
          icon: icon,
          title: title,
          titleTextStyle: texts.titleMedium,
          titlePadding: EdgeInsets.fromLTRB(
            side(24),
            icon == null ? side(24) : 0,
            side(24),
            content == null ? 20 : 0,
          ),
          content: content,
          contentTextStyle: texts.bodyMedium,
          contentPadding: around.copyWith(
            left: side(around.left),
            top: title == null && icon == null ? side(around.top) : null,
            right: side(around.right),
          ),
          insetPadding: insetPadding,
          scrollable: scrollable,
          actions: actions,
          // Beside or under each other, the edges of the buttons need room.
          buttonPadding: const EdgeInsets.symmetric(horizontal: 10),
          actionsOverflowButtonSpacing: 14,
        ),
      ),
    );
  }
}
