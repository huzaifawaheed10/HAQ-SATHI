import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/app_bootstrap.dart';
import 'package:haqsathi/app/bootstrap_error_app.dart';

void main() {
  testWidgets('shows a safe configuration error', (tester) async {
    await tester.pumpWidget(
      const BootstrapErrorApp(failure: BootstrapFailure.project),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('approved development project'), findsOneWidget);
    expect(find.textContaining('qhcritemlfkjzujqcqij'), findsNothing);
  });

  testWidgets('shows a safe initialization failure', (tester) async {
    await tester.pumpWidget(
      const BootstrapErrorApp(failure: BootstrapFailure.initialization),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('could not start'), findsOneWidget);
    expect(find.textContaining('sensitive-sdk-details'), findsNothing);
  });
}
