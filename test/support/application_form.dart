import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'feature_test_harness.dart';

/// The field of the lawyer application with this label.
Finder applicationField(String label) =>
    find.ancestor(of: fieldNamed(label), matching: find.byType(TextFormField));

/// Fills in everything but the name and the city, which the profile knows.
Future<void> fillInApplication(WidgetTester tester) async {
  await tester.enterText(applicationField('License number'), 'TEST-123');
  await tester.enterText(applicationField('Bar council'), 'Test Council');
  await tester.enterText(
    applicationField('Education'),
    'LLB, Synthetic University',
  );
  await tester.pump(const Duration(milliseconds: 500));
  // A field with the cursor would scroll itself back into view.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final areas = find.byType(DropdownButtonFormField<int>);
  await tester.ensureVisible(areas);
  await tester.pumpAndSettle();
  await tester.tap(areas);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Criminal law').last);
  await tester.pumpAndSettle();
}
