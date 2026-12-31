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
  final EdgeInsetsGeometry? contentPadding;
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
    return FilledButtonTheme(
      data: FilledButtonThemeData(style: key(KeyKind.main)),
      child: OutlinedButtonTheme(
        data: OutlinedButtonThemeData(style: key(KeyKind.quiet)),
        child: AlertDialog(
          icon: icon,
          title: title,
          titleTextStyle: texts.titleMedium,
          content: content,
          contentTextStyle: texts.bodyMedium,
          contentPadding: contentPadding,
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
