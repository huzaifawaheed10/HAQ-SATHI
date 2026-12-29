import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/platform/external_app.dart';

/// Opens [uri] in the browser. Without one it shows the address, which can
/// then be typed elsewhere.
Future<void> openPage(BuildContext context, WidgetRef ref, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened = await ref.read(externalAppProvider)(uri);
  } catch (_) {}
  if (!opened) {
    messenger.showSnackBar(SnackBar(content: Text(uri.toString())));
  }
}
