import 'package:material_ui/material_ui.dart';

/// What opens over a page takes the keyboard away for good. Flutter would give
/// the field the focus again when a menu, a window or a sheet closes, and the
/// keyboard would cover what the person wants to read next.
final class KeyboardObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final focus = FocusManager.instance.primaryFocus;
    final field = focus?.context?.findAncestorWidgetOfExactType<EditableText>();
    if (field != null) focus!.unfocus();
  }
}
