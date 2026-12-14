import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqsathi/app/haqsathi_app.dart';

void main() {
  testWidgets('app shell displays the localized brand title', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: HaqSathiApp()));
    await tester.pumpAndSettle();

    expect(find.text('HaqSathi'), findsOneWidget);
  });
}
