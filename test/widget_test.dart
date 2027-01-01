import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';
import 'support/fakes.dart';

void main() {
  testWidgets('app shell displays the localized brand title', (tester) async {
    await tester.startApp(TestWorld(settings: {'locale': 'en'}));

    expect(find.text('HaqSathi'), findsOneWidget);
  });
}
