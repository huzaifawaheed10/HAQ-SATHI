import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/report_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/presentation/report_lawyer_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import 'request_sent_navigation_test.dart' show FakePortfolio;

/// No earlier report attempt is saved on this device.
class _NoReportAttempt extends ReportAttemptStore {
  @override
  Future<String?> read(String owner, String lawyer) async => null;
}

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  testWidgets(
    'Report Lawyer shows the lawyer with city and what the admin can do',
    (tester) async {
      await pumpFeature(
        tester,
        screen: const ReportLawyerScreen(lawyerId: 'L1'),
        overrides: [
          ...signedInOverrides(auth),
          reportAttemptStoreProvider.overrideWithValue(_NoReportAttempt()),
          lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
        ],
      );

      // Design frame S20: the lawyer card shows specialty and city.
      expect(find.text('Synthetic Advocate'), findsOneWidget);
      expect(find.text('Family · Synthetic City'), findsOneWidget);
      expect(
        find.text('The admin can dismiss it or suspend the lawyer.'),
        findsOneWidget,
      );
      // No backend rule flags repeated reports yet.
      expect(find.text('Flagging serious or repeated reports'), findsOneWidget);
      expect(find.text('Not connected yet'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Send to Admin'),
        findsOneWidget,
      );
    },
  );
}
