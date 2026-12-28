import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/locale/app_locale_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Changes the language as the settings do. Most screens have no switch for it.
Future<void> chooseLanguage(WidgetTester tester, String code) async {
  ProviderScope.containerOf(tester.element(find.byType(Navigator).first))
      .read(appLocaleProvider.notifier)
      .select(code);
  await tester.pumpAndSettle();
}

/// The Back button of the phone.
Future<void> phoneBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Taps the [words] of a link inside a sentence.
Future<void> tapLink(
  WidgetTester tester,
  String words, {
  String? inside,
}) async {
  final sentence = find.textContaining(inside ?? words, findRichText: true);
  await tester.ensureVisible(sentence);
  await tester.pump();
  await tester.tapOnText(
    find.textRange.ofSubstring(words, descendentOf: sentence),
  );
}
