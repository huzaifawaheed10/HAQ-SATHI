import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/citizen_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/report_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:haqsathi/features/admin/presentation/admin_reports_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

typedef _Action = (String id, ReportDecision decision, String reason);

/// No reports about citizens; citizen_moderation_test.dart covers them.
class _NoCitizens implements CitizenModerationRepository {
  @override
  Future<List<CitizenReport>> reports(String admin) async => const [];

  @override
  Future<List<SuspendedCitizen>> suspended(String admin) async => const [];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class FakeModeration implements ReportModerationRepository {
  Completer<List<ModerationReport>>? hold;
  Object? error;
  List<ModerationReport> items = const [];
  int loads = 0;

  /// Holds an action, as a slow network would.
  Completer<void>? holdAction;
  ReportActionProblem? problem;
  final resolved = <_Action>[];

  /// What a check finds; null means the report could not be read.
  ReportCheck? found;
  final checked = <_Action>[];

  @override
  Future<List<ModerationReport>> reports(String adminId) async {
    loads++;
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
    await holdAction?.future;
    if (problem case final problem?) throw ReportActionFailure(problem);
  }

  @override
  Future<ReportCheck> check(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  }) async {
    checked.add((report.id, decision, reason));
    if (found case final found?) return found;
    throw const ReportActionFailure(ReportActionProblem.unconfirmed);
  }
}

class FakeActivity implements AdminActivityRepository {
  int loads = 0;

  @override
  Future<List<AuditEvent>> recent(String adminId) async {
    loads++;
    return const [];
  }
}

ModerationReport _openReport({
  String? lawyerName = 'Synthetic Lawyer A',
  bool lawyerSuspended = false,
}) => ModerationReport(
  id: 'r1',
  lawyerName: lawyerName,
  lawyerSuspended: lawyerSuspended,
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
  late FakeActivity activity;

  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeModeration();
    activity = FakeActivity();
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) => pumpFeature(
    tester,
    screen: const AdminReportsScreen(),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      reportModerationRepositoryProvider.overrideWithValue(repo),
      adminActivityRepositoryProvider.overrideWithValue(activity),
      citizenModerationRepositoryProvider.overrideWithValue(_NoCitizens()),
    ],
  );

  /// Long enough for a sheet, a dialog or a message to open or close. A
  /// progress bar never settles, so this does not wait for it.
  Future<void> transition(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Finder inSheet(String text) =>
      find.descendant(of: find.byType(BottomSheet), matching: find.text(text));
  Finder inDialog(String text) =>
      find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

  /// Opens the open report and types [reason] into its sheet.
  Future<void> openAndWrite(WidgetTester tester, String reason) async {
    await tapText(tester, 'Fee Dispute');
    await transition(tester);
    await tester.enterText(find.byType(TextField), reason);
    await tester.pump();
  }

  /// Presses an action in the sheet, then confirms it.
  Future<void> act(
    WidgetTester tester,
    String action, {
    String? confirm,
  }) async {
    await tester.tap(inSheet(action));
    await transition(tester);
    await tester.tap(inDialog(confirm ?? action));
    await transition(tester);
  }

  bool enabled(WidgetTester tester, String action) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(
          of: inSheet(action),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      )
      .enabled;

  String typed(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  group('list', () {
    testWidgets('loading shows progress', (tester) async {
      repo.hold = Completer<List<ModerationReport>>();
      await start(tester);

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('a failed load offers Try again, which loads the reports', (
      tester,
    ) async {
      repo.error = StateError('network');
      await start(tester);

      expect(find.text('Reports could not be loaded'), findsOneWidget);

      repo
        ..error = null
        ..hold = Completer<List<ModerationReport>>();
      await tapText(tester, 'Try again');

      // The retry shows that it is working.
      expect(find.text('Reports could not be loaded'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      repo.hold!.complete([_openReport()]);
      await settle(tester);

      expect(find.text('Report: Synthetic Lawyer A'), findsOneWidget);
    });

    testWidgets('an empty list shows the empty state', (tester) async {
      await start(tester);

      expect(find.text('No reports'), findsOneWidget);
    });

    testWidgets('open and closed reports are grouped into two sections', (
      tester,
    ) async {
      repo.items = [_openReport(), _closed];
      await start(tester);

      expect(find.text('1 open'), findsOneWidget);
      expect(find.text('Closed reports'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('Dismissed'), findsOneWidget);
    });

    testWidgets('each report names its lawyer', (tester) async {
      repo.items = [_openReport(lawyerName: null), _closed];
      await start(tester);

      expect(find.text('Report: Name not provided'), findsOneWidget);
      expect(find.text('Report: Synthetic Lawyer B'), findsOneWidget);
      // Only the article and helpline items still have no source.
      expect(find.text('Not connected yet'), findsNWidgets(2));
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
  });

  group('reason', () {
    testWidgets('both actions stay disabled until the reason is valid', (
      tester,
    ) async {
      repo.items = [_openReport()];
      await start(tester);
      await openAndWrite(tester, '');

      expect(enabled(tester, 'Suspend Lawyer'), isFalse);
      expect(enabled(tester, 'Dismiss'), isFalse);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(enabled(tester, 'Suspend Lawyer'), isFalse);
      expect(enabled(tester, 'Dismiss'), isFalse);

      await tester.enterText(find.byType(TextField), 'Checked the fee');
      await tester.pump();
      expect(enabled(tester, 'Suspend Lawyer'), isTrue);
      expect(enabled(tester, 'Dismiss'), isTrue);
    });

    testWidgets('a reason the server would find too long says so', (
      tester,
    ) async {
      repo.items = [_openReport()];
      await start(tester);
      // 600 letters with an accent each: the field counts 600 characters,
      // the server counts 1200.
      await openAndWrite(tester, 'e\u0301' * 600);

      expect(
        find.text('Keep the reason within 1000 characters.'),
        findsOneWidget,
      );
      expect(enabled(tester, 'Dismiss'), isFalse);
    });

    testWidgets('the actions stay above the keyboard', (tester) async {
      repo.items = [_openReport()];
      await start(tester);
      // The test phone, with a keyboard over the lower third.
      tester.view.physicalSize = const Size(720, 1650);
      tester.view.devicePixelRatio = 2;
      tester.view.viewInsets = const FakeViewPadding(bottom: 560);
      addTearDown(tester.view.resetViewInsets);
      await openAndWrite(tester, 'Checked the fee');

      await tester.ensureVisible(inSheet('Dismiss'));
      await transition(tester);

      expect(
        tester.getRect(inSheet('Dismiss')).bottom,
        lessThanOrEqualTo((1650 - 560) / 2),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('success', () {
    testWidgets('a dismissal is reported only once the server confirms', (
      tester,
    ) async {
      repo
        ..items = [_openReport()]
        ..holdAction = Completer<void>();
      await start(tester);
      await openAndWrite(tester, '  Not a fee issue ');
      await act(tester, 'Dismiss');

      // Sent, not answered yet: no success, no reload, nothing to press.
      expect(repo.resolved, [
        ('r1', ReportDecision.dismiss, 'Not a fee issue'),
      ]);
      expect(find.text('Report dismissed.'), findsNothing);
      expect(repo.loads, 1);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(enabled(tester, 'Dismiss'), isFalse);
      expect(enabled(tester, 'Suspend Lawyer'), isFalse);

      repo.items = [_closed];
      repo.holdAction!.complete();
      await transition(tester);

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Report dismissed.'), findsOneWidget);
      // The list and the activity list under it are read again.
      expect(repo.loads, 2);
      expect(activity.loads, 2);
      expect(find.text('0 open'), findsOneWidget);
    });

    testWidgets('suspending names the lawyer and says what it does', (
      tester,
    ) async {
      repo.items = [_openReport()];
      await start(tester);
      await openAndWrite(tester, 'Asked for money');

      await tester.tap(inSheet('Suspend Lawyer'));
      await transition(tester);

      expect(inDialog('Suspend Synthetic Lawyer A?'), findsOneWidget);
      for (final effect in [
        'removed from Find a lawyer',
        'no longer open their cases or take requests',
        'have not answered are cancelled',
        'can read it',
        'closed as "Action taken"',
        'Only an admin can reinstate',
      ]) {
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining(effect),
          ),
          findsOneWidget,
          reason: effect,
        );
      }

      // Cancel sends nothing and keeps the reason.
      await tester.tap(inDialog('Cancel'));
      await transition(tester);
      expect(repo.resolved, isEmpty);
      expect(typed(tester), 'Asked for money');

      await act(tester, 'Suspend Lawyer');
      expect(repo.resolved, [
        ('r1', ReportDecision.suspend, 'Asked for money'),
      ]);
      expect(find.text('Lawyer suspended and report closed.'), findsOneWidget);
      expect(repo.loads, 2);
    });

    testWidgets(
      'a lawyer without a name is still described before suspending',
      (tester) async {
        repo.items = [_openReport(lawyerName: null)];
        await start(tester);
        await openAndWrite(tester, 'Asked for money');

        await tester.tap(inSheet('Suspend Lawyer'));
        await transition(tester);

        expect(inDialog('Suspend this lawyer?'), findsOneWidget);
        expect(
          find.textContaining('This lawyer has not given a name.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('an already suspended lawyer only has the report closed', (
      tester,
    ) async {
      repo.items = [_openReport(lawyerSuspended: true)];
      await start(tester);
      await openAndWrite(tester, 'Same complaint');

      await tester.tap(inSheet('Suspend Lawyer'));
      await transition(tester);

      // The server does nothing else for this lawyer, so nothing else is said.
      expect(inDialog('Close this report?'), findsOneWidget);
      expect(
        find.textContaining('Synthetic Lawyer A is already suspended'),
        findsOneWidget,
      );
      expect(find.textContaining('Find a lawyer'), findsNothing);
      expect(find.textContaining('cancelled'), findsNothing);

      await tester.tap(inDialog('Close report'));
      await transition(tester);
      expect(repo.resolved, [('r1', ReportDecision.suspend, 'Same complaint')]);
      expect(find.text('Report closed.'), findsOneWidget);
    });
  });

  group('failure', () {
    testWidgets(
      'a refusal says not done, keeps the reason and can be retried',
      (tester) async {
        repo
          ..items = [_openReport()]
          ..problem = ReportActionProblem.notDone;
        await start(tester);
        await openAndWrite(tester, 'Not a fee issue');
        await act(tester, 'Dismiss');

        expect(find.textContaining('Not done.'), findsOneWidget);
        expect(find.text('Report dismissed.'), findsNothing);
        expect(typed(tester), 'Not a fee issue');
        expect(repo.loads, 1);
        expect(enabled(tester, 'Dismiss'), isTrue);

        repo.problem = null;
        await act(tester, 'Dismiss');
        expect(repo.resolved, hasLength(2));
        expect(find.text('Report dismissed.'), findsOneWidget);
      },
    );

    testWidgets('an unconfirmed action has to be checked before another try', (
      tester,
    ) async {
      repo
        ..items = [_openReport()]
        ..problem = ReportActionProblem.unconfirmed
        ..found = ReportCheck.stillOpen;
      await start(tester);
      await openAndWrite(tester, 'Asked for money');
      await act(tester, 'Suspend Lawyer');

      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      expect(typed(tester), 'Asked for money');
      expect(enabled(tester, 'Suspend Lawyer'), isFalse);
      expect(enabled(tester, 'Dismiss'), isFalse);
      // The check compares the reason that was sent, so it cannot be edited.
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);

      await tester.tap(inSheet('Check report'));
      await transition(tester);

      expect(repo.checked, [('r1', ReportDecision.suspend, 'Asked for money')]);
      expect(find.textContaining('Not done.'), findsOneWidget);
      expect(find.textContaining('Could not confirm.'), findsNothing);
      expect(typed(tester), 'Asked for money');
      expect(enabled(tester, 'Suspend Lawyer'), isTrue);
      expect(repo.resolved, hasLength(1));
    });

    testWidgets('a check that finds the action done reports success', (
      tester,
    ) async {
      repo
        ..items = [_openReport()]
        ..problem = ReportActionProblem.unconfirmed
        ..found = ReportCheck.done;
      await start(tester);
      await openAndWrite(tester, 'Asked for money');
      await act(tester, 'Suspend Lawyer');
      await tester.tap(inSheet('Check report'));
      await transition(tester);

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Lawyer suspended and report closed.'), findsOneWidget);
      expect(repo.resolved, hasLength(1));
      expect(repo.loads, 2);
    });

    testWidgets('a check without an answer keeps the actions blocked', (
      tester,
    ) async {
      repo
        ..items = [_openReport()]
        ..problem = ReportActionProblem.unconfirmed;
      await start(tester);
      await openAndWrite(tester, 'Asked for money');
      await act(tester, 'Dismiss');
      await tester.tap(inSheet('Check report'));
      await transition(tester);

      expect(find.textContaining('Still could not confirm.'), findsOneWidget);
      expect(enabled(tester, 'Dismiss'), isFalse);
      expect(typed(tester), 'Asked for money');

      await tester.tap(inSheet('Check report'));
      await transition(tester);
      expect(repo.checked, hasLength(2));
      expect(repo.resolved, hasLength(1));
    });

    testWidgets('leaving after an unconfirmed action reloads the list', (
      tester,
    ) async {
      repo
        ..items = [_openReport()]
        ..problem = ReportActionProblem.unconfirmed;
      await start(tester);
      await openAndWrite(tester, 'Asked for money');
      await act(tester, 'Dismiss');
      expect(repo.loads, 1);

      await tester.binding.handlePopRoute();
      await transition(tester);

      expect(find.byType(BottomSheet), findsNothing);
      expect(repo.loads, 2);
    });

    testWidgets('a report resolved by someone else has nothing left to press', (
      tester,
    ) async {
      repo
        ..items = [_openReport()]
        ..problem = ReportActionProblem.alreadyResolved;
      await start(tester);
      await openAndWrite(tester, 'Not a fee issue');
      await act(tester, 'Dismiss');

      expect(
        find.textContaining('Not done. This report was already resolved'),
        findsOneWidget,
      );
      expect(find.text('Report dismissed.'), findsNothing);
      expect(inSheet('Dismiss'), findsNothing);
      expect(inSheet('Suspend Lawyer'), findsNothing);
      expect(repo.loads, 2);

      // A second quick tap must not also close the page under the sheet.
      await tester.tap(inSheet('Back to reports'));
      await tester.tap(inSheet('Back to reports'), warnIfMissed: false);
      await transition(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(AdminReportsScreen), findsOneWidget);
    });

    testWidgets('a check that finds another decision says the same', (
      tester,
    ) async {
      repo
        ..items = [_openReport()]
        ..problem = ReportActionProblem.unconfirmed
        ..found = ReportCheck.resolvedOtherwise;
      await start(tester);
      await openAndWrite(tester, 'Not a fee issue');
      await act(tester, 'Dismiss');
      await tester.tap(inSheet('Check report'));
      await transition(tester);

      expect(
        find.textContaining('Not done. This report was already resolved'),
        findsOneWidget,
      );
      expect(inSheet('Dismiss'), findsNothing);
      expect(repo.loads, 2);
    });
  });

  group('double taps', () {
    testWidgets('two taps on a report open it once', (tester) async {
      repo.items = [_openReport()];
      await start(tester);

      await tester.tap(find.text('Fee Dispute'));
      await tester.tap(find.text('Fee Dispute'), warnIfMissed: false);
      await transition(tester);

      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('two taps on an action and on its confirmation send one', (
      tester,
    ) async {
      repo
        ..items = [_openReport()]
        ..holdAction = Completer<void>();
      await start(tester);
      await openAndWrite(tester, 'Not a fee issue');

      await tester.tap(inSheet('Dismiss'));
      await tester.tap(inSheet('Dismiss'), warnIfMissed: false);
      await transition(tester);
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(inDialog('Dismiss'));
      await tester.tap(inDialog('Dismiss'), warnIfMissed: false);
      await transition(tester);

      expect(repo.resolved, hasLength(1));
      // The second tap did not close the sheet under the dialog either.
      expect(find.byType(BottomSheet), findsOneWidget);

      repo.holdAction!.complete();
      await transition(tester);
      expect(find.text('Report dismissed.'), findsOneWidget);
    });

    testWidgets('the sheet stays open while an action is on its way', (
      tester,
    ) async {
      repo
        ..items = [_openReport()]
        ..holdAction = Completer<void>();
      await start(tester);
      await openAndWrite(tester, 'Not a fee issue');
      await act(tester, 'Dismiss');

      await tester.binding.handlePopRoute();
      await tester.tapAt(const Offset(20, 20));
      await transition(tester);
      expect(find.byType(BottomSheet), findsOneWidget);

      repo.holdAction!.complete();
      await transition(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Report dismissed.'), findsOneWidget);
    });
  });

  testWidgets('a closed report shows no actions', (tester) async {
    repo.items = [_closed];
    await start(tester);
    await tapText(tester, 'Rude behaviour');
    await transition(tester);

    expect(find.text('This report is closed.'), findsOneWidget);
    expect(inSheet('Dismiss'), findsNothing);
    expect(inSheet('Suspend Lawyer'), findsNothing);
  });

  testWidgets('the messages are shown in Urdu', (tester) async {
    repo
      ..items = [_openReport()]
      ..problem = ReportActionProblem.unconfirmed;
    await start(tester, locale: const Locale('ur'));

    expect(find.text('رپورٹ: Synthetic Lawyer A'), findsOneWidget);
    await openAndWrite(tester, 'Asked for money');
    await tester.tap(inSheet('وکیل معطل کریں'));
    await transition(tester);
    expect(inDialog('Synthetic Lawyer A کو معطل کریں؟'), findsOneWidget);
    await tester.tap(inDialog('وکیل معطل کریں'));
    await transition(tester);

    expect(find.textContaining('تصدیق نہیں ہو سکی۔'), findsOneWidget);
    expect(inSheet('رپورٹ چیک کریں'), findsOneWidget);
  });

  testWidgets('English details keep their order in Urdu', (tester) async {
    repo.items = [_openReport()];
    await start(tester, locale: const Locale('ur'));
    await tapText(tester, 'رپورٹ: Synthetic Lawyer A');
    await transition(tester);

    final details = find.textContaining('Asked for extra payment');
    // The full stop follows the last word, on its right.
    expect(
      drawnLeft(tester, details, '.'),
      greaterThan(drawnLeft(tester, details, 'fee')),
    );
  });
}
