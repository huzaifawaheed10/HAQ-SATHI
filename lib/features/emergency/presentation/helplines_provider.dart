import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/helpline_repository.dart';
import '../domain/helpline.dart';

/// The helplines to show: at once the ones that came with the app, then the
/// last list on this phone, then the one on the server. Never an empty list.
final helplinesProvider =
    NotifierProvider.autoDispose<HelplinesController, List<Helpline>>(
      HelplinesController.new,
    );

final class HelplinesController extends Notifier<List<Helpline>> {
  @override
  List<Helpline> build() {
    unawaited(_load());
    return bundledHelplines;
  }

  Future<void> _load() async {
    void show(List<Helpline>? lines) {
      if (ref.mounted && lines != null && lines.isNotEmpty) state = lines;
    }

    try {
      final repository = ref.read(helplineRepositoryProvider);
      show(await repository.onPhone());
      show(await repository.load());
    } catch (_) {
      // What is on the screen stays.
    }
  }
}
