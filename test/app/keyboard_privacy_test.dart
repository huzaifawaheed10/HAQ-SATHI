import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_forms.dart';
import '../support/app_harness.dart';
import '../support/feature_test_harness.dart';

/// What is typed here is public, or names a lawyer of the public list.
const _public = {'the name of a lawyer', 'the lawyer profile'};

void main() {
  /// The fields on the screen that let the keyboard learn from them.
  List<String> learnedFrom(WidgetTester tester, Finder fields) => [
    for (final field in tester.widgetList<EditableText>(fields))
      if (field.enableIMEPersonalizedLearning) field.controller.text,
  ];

  // A keyboard that learns offers the words again in other apps, to anyone
  // who uses the phone, and may send them to its maker.
  for (final form in typingPlaces) {
    if (_public.contains(form.name)) continue;
    testWidgets('the keyboard learns nothing from ${form.name}', (
      tester,
    ) async {
      final app = await pumpApp(tester, account: form.account);
      await form.open(app);
      await form.fill(app);

      final fields = find.byType(EditableText);
      expect(fields, findsWidgets);
      expect(learnedFrom(tester, fields), isEmpty);
    });
  }

  testWidgets("the keyboard learns nothing from a lawyer's phone numbers", (
    tester,
  ) async {
    final form = typingPlaces.singleWhere(
      (form) => form.name == 'the lawyer profile',
    );
    final app = await pumpApp(tester, account: form.account);
    await form.open(app);

    for (final label in ['Phone', 'Emergency contact']) {
      final field = find.descendant(
        of: fieldNamed(label),
        matching: find.byType(EditableText),
      );
      expect(field, findsOneWidget);
      expect(learnedFrom(tester, field), isEmpty, reason: label);
    }
  });
}
