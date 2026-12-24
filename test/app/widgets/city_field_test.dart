import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/city_field.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/choose_city.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  Future<TextEditingController> pump(
    WidgetTester tester,
    String stored, {
    Locale locale = const Locale('en'),
  }) async {
    final controller = TextEditingController(text: stored);
    addTearDown(controller.dispose);
    await pumpFeature(
      tester,
      locale: locale,
      overrides: signedInOverrides(auth),
      screen: Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [CityField(controller: controller, label: 'City')],
        ),
      ),
    );
    return controller;
  }

  testWidgets('an Urdu choice is stored by its English name', (tester) async {
    final controller = await pump(tester, '', locale: const Locale('ur'));
    expect(find.text('کوئی شہر نہیں'), findsOneWidget);

    await chooseCity(tester, 'پشاور');

    expect(controller.text, 'Peshawar');
    expect(find.text('پشاور'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a city that is not in the list can be typed', (tester) async {
    final controller = await pump(tester, 'Lahore');
    expect(find.text('Lahore'), findsOneWidget);

    await chooseCity(tester, 'Other city');
    expect(controller.text, isEmpty);
    await tester.enterText(find.byType(TextField), 'Tangi');
    expect(controller.text, 'Tangi');
    expect(find.text('Other city'), findsOneWidget);
  });

  testWidgets('a saved city is found, or else shown as it was typed', (
    tester,
  ) async {
    await pump(tester, 'پشاور');
    expect(find.text('Peshawar'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    await pump(tester, 'Tangi');
    expect(find.text('Other city'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Tangi'), findsOneWidget);
  });
}
