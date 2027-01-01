import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../support/app_forms.dart';
import '../support/app_harness.dart';

/// The keyboard covers half of the page, so it only comes when somebody taps a
/// field.
void main() {
  for (final form in appForms) {
    testWidgets(
      '${form.name}: the keyboard does not come back after a question '
      'over the page',
      (tester) async {
        final app = await pumpApp(tester, account: form.account);
        await form.open(app);
        await form.fill(app);
        expect(tester.testTextInput.isVisible, isTrue);

        await app.back();
        await app.tapText('Keep editing');

        expect(form.typed(), findsOneWidget);
        expect(tester.testTextInput.isVisible, isFalse);
      },
    );
  }

  test('no page takes the focus from its scope, which gives it back to the '
      'field later', () {
    expect([
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          if (file.readAsStringSync().contains(
            'FocusScope.of(context).unfocus()',
          ))
            file.path,
    ], isEmpty);
  });
}
