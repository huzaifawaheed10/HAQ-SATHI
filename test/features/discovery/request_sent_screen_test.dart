import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/presentation/request_sent_screen.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

void main() {
  late FakeCitizenSession auth;

  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  testWidgets('success shows the lawyer, purpose and hidden phone number', (
    tester,
  ) async {
    await pumpFeature(
      tester,
      screen: const RequestSentScreen(
        lawyerName: 'Adv. Tariq Mahmood',
        purpose: 'legal_issue',
      ),
      overrides: signedInOverrides(auth),
    );

    expect(find.text('Request sent'), findsOneWidget);
    expect(
      find.text(
        'Adv. Tariq Mahmood will review it. You will see the status in History.',
      ),
      findsOneWidget,
    );
    expect(find.text('Legal issue'), findsOneWidget);
    expect(find.text('Hidden until accepted'), findsOneWidget);
    expect(find.text('What happens next'), findsOneWidget);
  });

  testWidgets('a legal_issue request shows Legal issue, not Consultation', (
    tester,
  ) async {
    await pumpFeature(
      tester,
      screen: const RequestSentScreen(purpose: 'legal_issue'),
      overrides: signedInOverrides(auth),
    );

    expect(find.text('Legal issue'), findsOneWidget);
    expect(find.text('Consultation'), findsNothing);
  });

  testWidgets('a blank name falls back to The lawyer', (tester) async {
    await pumpFeature(
      tester,
      screen: const RequestSentScreen(lawyerName: '   '),
      overrides: signedInOverrides(auth),
    );

    expect(
      find.text(
        'The lawyer will review it. You will see the status in History.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('missing details fall back to a neutral summary', (tester) async {
    await pumpFeature(
      tester,
      screen: const RequestSentScreen(),
      overrides: signedInOverrides(auth),
    );

    expect(
      find.text(
        'The lawyer will review it. You will see the status in History.',
      ),
      findsOneWidget,
    );
    expect(find.text('Consultation'), findsOneWidget);
  });

  testWidgets('View in History navigates to History', (tester) async {
    await pumpFeature(
      tester,
      screen: const RequestSentScreen(purpose: 'emergency'),
      overrides: signedInOverrides(auth),
    );
    // "Emergency" also labels the citizen navigation tab, so match at least one.
    expect(find.text('Emergency'), findsWidgets);

    await tapText(tester, 'View in History');
    expect(find.text('STUB /citizen/history'), findsOneWidget);
  });

  testWidgets('Back to lawyers returns to the lawyer directory', (
    tester,
  ) async {
    await pumpFeature(
      tester,
      screen: const RequestSentScreen(),
      overrides: signedInOverrides(auth),
    );

    await tapText(tester, 'Back to lawyers');
    expect(find.text('STUB /citizen/lawyers'), findsOneWidget);
  });
}
