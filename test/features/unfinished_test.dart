import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/release_view.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_overview_repository.dart';

import '../support/app_harness.dart';
import 'admin/admin_overview_screen_test.dart' show FakeOverview;

const _admin = AccountStatus(
  role: AccountRole.admin,
  isActive: true,
  lawyerStatus: null,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

/// A release shows nothing that does not work yet.
void main() {
  for (final release in [true, false]) {
    final kind = release ? 'a release build' : 'a debug build';

    testWidgets('$kind: the admin pages', (tester) async {
      final app = await pumpApp(
        tester,
        account: _admin,
        overrides: [
          showUnfinishedProvider.overrideWithValue(!release),
          // No figures from the server.
          adminOverviewRepositoryProvider.overrideWithValue(FakeOverview()),
        ],
      );
      await app.go(adminOverviewPath);
      final none = release ? findsNothing : findsWidgets;
      expect(find.text('Not connected yet'), none);
      expect(find.text('Content'), release ? findsNothing : findsOneWidget);
      expect(find.text('Most opened articles, last 30 days'), none);

      await app.go(adminReportsPath);
      expect(find.text('Not connected yet'), none);
      expect(find.text('Helplines'), none);
      expect(find.text('Article summary audit'), none);
    });

    testWidgets('$kind: the report page', (tester) async {
      final app = await pumpApp(
        tester,
        overrides: [showUnfinishedProvider.overrideWithValue(!release)],
      );
      await app.go('$lawyerDirectoryPath/L1/report');
      expect(
        find.text('Flagging serious or repeated reports'),
        release ? findsNothing : findsOneWidget,
      );
      expect(
        find.text('Not connected yet'),
        release ? findsNothing : findsOneWidget,
      );
    });
  }
}
