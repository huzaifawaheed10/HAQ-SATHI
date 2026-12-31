import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'feature_test_harness.dart';

/// Opens the list of cities and presses the one called [name]. The list is
/// long, and only what is near the screen exists.
Future<void> chooseCity(WidgetTester tester, String name) async {
  await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  final item = find.widgetWithText(DropdownMenuItem<String>, name);
  final menu = find.byType(Scrollable).last;
  // From the top, whichever city was chosen before.
  await tester.drag(menu, const Offset(0, 3000));
  await tester.pumpAndSettle();
  for (var i = 0; i < 40 && item.evaluate().isEmpty; i++) {
    await tester.drag(menu, const Offset(0, -100));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(item.last);
  await tester.pumpAndSettle();
  await tester.tap(item.last);
  await tester.pumpAndSettle();
}

/// Types a city that is not in the list.
Future<void> typeCity(WidgetTester tester, String name) async {
  await chooseCity(tester, 'Other city');
  await tester.enterText(fieldNamed('City name'), name);
  await tester.pumpAndSettle();
}
