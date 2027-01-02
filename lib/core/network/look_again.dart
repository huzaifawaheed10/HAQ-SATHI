import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Loads the provider of [ref] again every 30 seconds while the app is open.
void lookAgain(Ref ref) {
  final timer = Timer.periodic(const Duration(seconds: 30), (_) {
    final open = switch (WidgetsBinding.instance.lifecycleState) {
      null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
      _ => false,
    };
    if (open) ref.invalidateSelf();
  });
  ref.onDispose(timer.cancel);
}
