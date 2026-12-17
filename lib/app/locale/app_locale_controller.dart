import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A session-only UI preference. It carries no account or authorization data.
final appLocaleProvider = NotifierProvider<AppLocaleController, Locale?>(
  AppLocaleController.new,
);

final class AppLocaleController extends Notifier<Locale?> {
  @override
  Locale? build() => null;

  void select(String languageCode) {
    if (languageCode == 'en' || languageCode == 'ur') {
      state = Locale(languageCode);
    }
  }
}
