import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_controls.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_fonts.dart';
import '../support/app_forms.dart';
import '../support/app_harness.dart';
import '../support/design_checks.dart';
import '../support/feature_test_harness.dart';
import '../support/phone_fit.dart';

/// The button of a long form is far below its first field. What is wrong there
/// has to come in sight, or the button seems to do nothing.
void main() {
  setUpAll(loadAppFonts);

  for (final (name, button, wrong) in <(String, String, _Wrong)>[
    ('the lawyer application', 'Submit application', null),
    (
      'the lawyer profile',
      'Save Profile Changes',
      ('Experience in years', 'some'),
    ),
    (
      'the citizen profile',
      'Save Profile',
      ('Phone (shared with a lawyer only after they accept)', '12'),
    ),
    ('a helpline', 'Save', null),
    ('a new case', 'Save Case', null),
  ]) {
    testWidgets('$name shows its first mistake', (tester) async {
      final form = typingPlaces.singleWhere((form) => form.name == name);
      final app = await pumpApp(tester, account: form.account);
      await form.open(app);
      if (wrong case (final label, final typed)?) {
        await tester.enterText(fieldNamed(label), typed);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      usePhone(tester);
      await app.wait(const Duration(seconds: 1));
      await scrollToEnd(tester);

      await tester.tap(find.text(button).last);
      await app.wait(const Duration(seconds: 1));

      final field = find
          .ancestor(
            of: find.byWidgetPredicate(
              (widget) =>
                  widget is InputDecorator &&
                  widget.decoration.errorText != null,
            ),
            matching: find.byType(LabeledField),
          )
          .evaluate()
          .first;
      final whole = rectOf(field);
      expect(whole.top, greaterThanOrEqualTo(clockBar));
      expect(
        seen(field.renderObject! as RenderBox),
        whole,
        reason: 'all of the field, with its name and what is wrong',
      );
    });
  }

  testWidgets('a missing choice is said in the letters of a wrong field', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Material(
          child: Column(
            children: [
              TextField(decoration: InputDecoration(errorText: 'field')),
              FieldMistake('choice'),
            ],
          ),
        ),
      ),
    );
    final [field, choice] = [
      for (final words in ['field', 'choice'])
        tester.renderObject<RenderParagraph>(find.text(words)).text.style!,
    ];
    expect(choice.fontSize, field.fontSize);
    expect(choice.fontWeight, field.fontWeight);
    expect(choice.color, field.color);
  });
}

typedef _Wrong = (String label, String typed)?;
