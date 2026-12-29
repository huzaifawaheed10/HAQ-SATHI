import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/data/citizen_suspension_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/admin/data/citizen_moderation_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/presentation/admin_activity_list.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/design_frames.dart';

final class _Moderation implements CitizenModerationRepository {
  final done = <String>[];
  var fails = false;
  var reportList = <CitizenReport>[
    CitizenReport(
      id: 'k1',
      citizenName: 'Synthetic Citizen',
      lawyerName: 'Synthetic Lawyer',
      reason: 'Threats',
      details: 'Synthetic details.',
      open: true,
      createdAt: DateTime(2026, 12, 1),
    ),
  ];
  var suspendedList = <SuspendedCitizen>[];

  @override
  Future<List<CitizenReport>> reports(String admin) async => reportList;

  @override
  Future<List<SuspendedCitizen>> suspended(String admin) async => suspendedList;

  @override
  Future<void> resolve(
    String admin,
    String reportId, {
    required bool suspend,
    required String reason,
  }) async {
    if (fails) throw const CitizenModerationFailure();
    done.add('${suspend ? 'suspend' : 'dismiss'} $reportId: $reason');
    reportList = [];
    if (suspend) {
      suspendedList = const [
        SuspendedCitizen(
          userId: 'u7',
          name: 'Synthetic Citizen',
          reason: 'Synthetic reason.',
        ),
      ];
    }
  }

  @override
  Future<void> reinstate(String admin, String userId, String reason) async {
    done.add('reinstate $userId: $reason');
    suspendedList = [];
  }
}

Future<void> _show(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);

void main() {
  late _Moderation moderation;
  setUp(() => moderation = _Moderation());

  Future<RunningApp> start(WidgetTester tester) async {
    final app = await pumpApp(
      tester,
      account: administrator,
      overrides: [
        citizenModerationRepositoryProvider.overrideWithValue(moderation),
      ],
    );
    await app.go(adminReportsPath);
    await _show(tester, find.text('Reports about citizens'));
    return app;
  }

  testWidgets('the administrator suspends after a reason and a warning', (
    tester,
  ) async {
    final app = await start(tester);
    expect(find.textContaining('Threats'), findsOneWidget);
    await _show(tester, find.text('Suspend account'));
    await app.tapText('Suspend account');
    expect(
      find.textContaining('Do not name the person who reported'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Accepted requests and cases stay'),
      findsOneWidget,
    );
    expect(find.textContaining('open requests end'), findsNothing);
    await app.tapText('Confirm suspension');
    expect(moderation.done, isEmpty);
    expect(find.text('Write a reason.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Synthetic reason.');
    await app.tapText('Confirm suspension');
    expect(moderation.done, ['suspend k1: Synthetic reason.']);
    await _show(tester, find.text('Reinstate account'));
    await app.tapText('Reinstate account');
    await tester.enterText(find.byType(TextField), 'Synthetic appeal.');
    await app.tapText('Confirm reinstatement');
    expect(moderation.done.last, 'reinstate u7: Synthetic appeal.');
    expect(find.text('Reinstate account'), findsNothing);
  });

  testWidgets('a report is dismissed, and a failure is said', (tester) async {
    moderation.fails = true;
    final app = await start(tester);
    await _show(tester, find.text('Dismiss report'));
    await app.tapText('Dismiss report');
    await tester.enterText(find.byType(TextField), 'Synthetic.');
    await app.tapText('Confirm');
    expect(find.textContaining('Could not confirm'), findsOneWidget);
    moderation.fails = false;
    await _show(tester, find.text('Dismiss report'));
    await app.tapText('Dismiss report');
    await tester.enterText(find.byType(TextField), 'Synthetic.');
    await app.tapText('Confirm');
    expect(moderation.done, ['dismiss k1: Synthetic.']);
  });

  for (final (who, consent) in [
    ('a suspended citizen', true),
    // A new account that is suspended from the start.
    ('somebody who signed up again after a suspension', false),
  ]) {
    testWidgets('$who reads the reason, and can delete the account', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        account: AccountStatus(
          role: AccountRole.citizen,
          isActive: false,
          lawyerStatus: null,
          requiredConsentVersion: reviewedDevelopmentConsentVersion,
          hasCurrentConsent: consent,
        ),
        overrides: [
          citizenSuspensionProvider.overrideWith(
            (ref) async => 'Synthetic reason.',
          ),
        ],
      );
      expect(app.path, '/account');
      expect(find.textContaining('Synthetic reason.'), findsOneWidget);
      expect(find.text('Delete my account'), findsOneWidget);
    });
  }

  testWidgets('the activity says that a suspended citizen came back', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      account: administrator,
      overrides: [
        recentActivityProvider.overrideWith(
          (ref) async => [
            AuditEvent(
              id: 'e1',
              action: 'citizen_suspended_again',
              targetType: 'citizen',
              occurredAt: DateTime(2026, 12, 28),
              reason: 'Synthetic reason.',
            ),
          ],
        ),
      ],
    );
    await app.go(adminReportsPath);
    await _show(
      tester,
      find.textContaining(
        'A suspended citizen signed up again and is still suspended',
      ),
    );
  });
}
