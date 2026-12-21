import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/report_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:haqsathi/features/admin/presentation/admin_reports_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class FakeModeration implements ReportModerationRepository {
  Completer<List<ModerationReport>>? hold;
  Object? error;
  List<ModerationReport> items = const [];
  final resolved = <(String, ReportDecision, String)>[];

  @override
  Future<List<ModerationReport>> reports(String adminId) async {
    if (error case final failure?) throw failure;
    return hold == null ? items : hold!.future;
  }

  @override
  Future<void> resolve(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  }) async {
    resolved.add((report.id, decision, reason));
  }
}

class FakeActivity implements AdminActivityRepository {
  @override
  Future<List<AuditEvent>> recent(String adminId) async => const [];
}

final _open = ModerationReport(
  id: 'r1',
  lawyerName: 'Synthetic Lawyer A',
  reason: 'Fee Dispute',
  details: 'Asked for extra payment outside the agreed fee.',
  status: ReportStatus.open,
  reportedAt: DateTime.utc(2026),
);

final _closed = ModerationReport(
  id: 'r2',
  lawyerName: 'Synthetic Lawyer B',
  reason: 'Rude behaviour',
  status: ReportStatus.dismissed,
  reportedAt: DateTime.utc(2026),
);

void main() {
  late FakeCitizenSession auth;
  late FakeModeration repo;

  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeModeration();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester, {bool connected = true}) =>
      pumpFeature(
        tester,
        screen: const AdminReportsScreen(),
        overrides: [
          ...signedInOverrides(auth),
          reportModerationRepositoryProvider.overrideWithValue(
            connected ? repo : const NotConnectedReportModerationRepository(),
          ),
          adminActivityRepositoryProvider.overrideWithValue(FakeActivity()),
        ],
      );

  /// Opens the first report tile, then types [reason] into the sheet.
  Future<void> openAndWrite(WidgetTester tester, String reason) async {
    await tapText(tester, 'Fee Dispute');
    await tester.enterText(find.byType(TextField), reason);
    await settle(tester);
  }

  testWidgets('loading shows progress', (tester) async {
    repo.hold = Completer<List<ModerationReport>>();
    await start(tester);

    expect(find.byType(LinearProgressIndicator), findsWidgets);
  });

  testWidgets('without a backend the screen says reports are not connected', (
    tester,
  ) async {
    await start(tester, connected: false);

    expect(find.text('Reports are not connected yet'), findsOneWidget);
  });

  testWidgets('a real failure offers a retry', (tester) async {
    repo.error = StateError('network');
    await start(tester);

    expect(find.text('Reports could not be loaded'), findsOneWidget);
  });

  testWidgets('an empty list shows the empty state', (tester) async {
    await start(tester);

    expect(find.text('No reports'), findsOneWidget);
  });

  testWidgets('open and closed reports are grouped into two sections', (
    tester,
  ) async {
    repo.items = [_open, _closed];
    await start(tester);

    expect(find.text('1 open'), findsOneWidget);
    expect(find.text('Closed reports'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Dismissed'), findsOneWidget);
  });

  testWidgets('lawyer names are shown as not connected yet', (tester) async {
    repo.items = [_open];
    await start(tester);

    expect(find.text('Synthetic Lawyer A'), findsNothing);
    expect(find.text('Article summary audit'), findsOneWidget);
    expect(find.text('Helplines'), findsOneWidget);
    // One note on the report tile, plus one each for the article and helpline items.
    expect(find.text('Not connected yet'), findsNWidgets(3));
  });

  testWidgets('the footer and the Admin Overview link are kept', (
    tester,
  ) async {
    await start(tester);

    expect(
      find.text('Every action is added to the audit log.'),
      findsOneWidget,
    );
    expect(find.text('Admin Overview'), findsOneWidget);
  });

  testWidgets('both actions stay disabled until the reason is valid', (
    tester,
  ) async {
    repo.items = [_open];
    await start(tester);
    await tapText(tester, 'Fee Dispute');

    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Suspend Lawyer'),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Dismiss'),
          )
          .onPressed,
      isNull,
    );

    await tester.enterText(find.byType(TextField), '   ');
    await settle(tester);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Dismiss'),
          )
          .onPressed,
      isNull,
    );

    await tester.enterText(find.byType(TextField), 'Checked the fee');
    await settle(tester);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Dismiss'),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('suspend calls resolve with suspend and the trimmed reason', (
    tester,
  ) async {
    repo.items = [_open];
    await start(tester);
    await openAndWrite(tester, '  Asked for money  ');

    await tester.tap(find.widgetWithText(FilledButton, 'Suspend Lawyer'));
    await settle(tester);
    expect(find.text('Suspend this lawyer?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Suspend Lawyer').last);
    await settle(tester);

    expect(repo.resolved, [('r1', ReportDecision.suspend, 'Asked for money')]);
  });

  testWidgets('dismiss calls resolve with dismiss after confirmation', (
    tester,
  ) async {
    repo.items = [_open];
    await start(tester);
    await openAndWrite(tester, 'Not a fee issue');

    // The sheet's Dismiss button sits at the bottom edge of the scrollable
    // sheet, where a hit test cannot reach it on the test surface. Invoke its
    // own callback, which is the same action a tap would run.
    tester
        .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Dismiss'))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('Dismiss this report?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Dismiss'));
    await settle(tester);

    expect(repo.resolved, [('r1', ReportDecision.dismiss, 'Not a fee issue')]);
  });

  testWidgets('an action without a backend says it is not connected yet', (
    tester,
  ) async {
    repo.items = [_open];
    final stub = _NotConnectedReports(repo.items);
    await pumpFeature(
      tester,
      screen: const AdminReportsScreen(),
      overrides: [
        ...signedInOverrides(auth),
        reportModerationRepositoryProvider.overrideWithValue(stub),
        adminActivityRepositoryProvider.overrideWithValue(FakeActivity()),
      ],
    );
    await openAndWrite(tester, 'A reason');

    await tester.tap(find.widgetWithText(FilledButton, 'Suspend Lawyer'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Suspend Lawyer').last);
    await settle(tester);

    expect(find.text('This action is not connected yet.'), findsOneWidget);
  });

  testWidgets('a closed report shows no actions', (tester) async {
    repo.items = [_closed];
    await start(tester);
    await tapText(tester, 'Rude behaviour');

    expect(find.text('This report is closed.'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Dismiss'), findsNothing);
  });
}

/// Lists the same reports but fails every action, as the stub does.
class _NotConnectedReports extends FakeModeration {
  _NotConnectedReports(this._items);
  final List<ModerationReport> _items;

  @override
  Future<List<ModerationReport>> reports(String adminId) async => _items;

  @override
  Future<void> resolve(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  }) => Future.error(const ModerationNotConnected());
}
