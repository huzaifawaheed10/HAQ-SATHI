import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/admin/data/citizen_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/report_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:haqsathi/features/admin/presentation/admin_reports_screen.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/domain/article_review.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_admin_content.dart';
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
  List<AuditEvent> events = const [];
  Object? error;
  int loads = 0;

  @override
  Future<List<AuditEvent>> recent(String adminId) async {
    loads++;
    if (error case final failure?) throw failure;
    return events;
  }

  @override
  Future<LogSummary> summary(String adminId) async =>
      (approvalsToday: 3, rejectionsToday: 2, suspensionsThisWeek: 1);
}

class _Rights implements RightsContentRepository {
  @override
  Future<List<RightsArticle>> articles() async => const [_article, _other];
}

const _article = RightsArticle(
  no: '10',
  title: 'Synthetic title',
  category: 'police',
  keywords: ['arrest'],
  simpleEn: 'Synthetic summary.',
  simpleUr: 'مصنوعی خلاصہ۔',
);
const _other = RightsArticle(
  no: '14',
  title: 'Synthetic title',
  category: 'police',
  keywords: ['privacy'],
  simpleEn: 'Synthetic summary.',
  simpleUr: 'مصنوعی خلاصہ۔',
);

ModerationReport _openReport({
  String id = 'r1',
  String? lawyerName = 'Synthetic Lawyer A',
  bool lawyerSuspended = false,
  int reporters = 0,
  DateTime? at,
}) => ModerationReport(
  id: id,
  lawyerName: lawyerName,
  lawyerSuspended: lawyerSuspended,
  reporters: reporters,
  reason: 'Fee Dispute',
  details: 'Asked for extra payment outside the agreed fee.',
  status: ReportStatus.open,
  reportedAt: at ?? DateTime.utc(2026),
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
  late FakeAdminContent content;

  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeModeration();
    activity = FakeActivity();
    content = FakeAdminContent();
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
      rightsContentRepositoryProvider.overrideWithValue(_Rights()),
      ...content.overrides,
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

  /// Presses [action] on the card of the open report and types [reason] into
  /// the sheet that opens.
  Future<void> openAndWrite(
    WidgetTester tester,
    String reason, [
    String action = 'Dismiss',
  ]) async {
    await tapText(tester, action);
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

      expect(find.text('Synthetic Lawyer A'), findsOneWidget);
    });

    testWidgets('an empty list shows the empty state', (tester) async {
      await start(tester);

      expect(find.text('No open reports'), findsOneWidget);
      expect(find.text('No closed reports.'), findsOneWidget);
      expect(find.text('0 Open'), findsOneWidget);
    });

    testWidgets('open and closed reports are grouped into two sections', (
      tester,
    ) async {
      repo.items = [_openReport(), _closed];
      await start(tester);

      expect(find.text('1 Open'), findsOneWidget);
      expect(find.text('Closed reports'), findsOneWidget);
      expect(find.text('Dismissed'), findsOneWidget);
    });

    testWidgets('each report names its lawyer', (tester) async {
      repo.items = [_openReport(lawyerName: null), _closed];
      await start(tester);

      expect(find.text('Name not provided'), findsOneWidget);
      expect(find.text('Synthetic Lawyer B'), findsOneWidget);
    });

    testWidgets('the report that waits longest stands at the top', (
      tester,
    ) async {
      // The server sends the newest one first.
      repo.items = [
        _openReport(
          id: 'r9',
          lawyerName: 'Synthetic Lawyer New',
          at: DateTime.utc(2026, 5),
        ),
        _openReport(at: DateTime.utc(2026, 4)),
      ];
      await start(tester);

      expect(find.text('Synthetic Lawyer A'), findsOneWidget);
      // Its buttons come first, and only the other one is named again.
      expect(find.text('Report: Synthetic Lawyer New'), findsOneWidget);
      expect(find.text('Report: Synthetic Lawyer A'), findsNothing);
      final first = find.widgetWithText(FilledButton, 'Suspend Lawyer').first;
      expect(
        tester.getTopLeft(first).dy,
        lessThan(
          tester.getTopLeft(find.text('Report: Synthetic Lawyer New')).dy,
        ),
      );
    });

    testWidgets('three reports flag a lawyer in red', (tester) async {
      repo.items = [_openReport(reporters: 3)];
      await start(tester);
      expect(find.text('Reported by 3 people'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      repo.items = [_openReport()];
      await start(tester);
      expect(find.textContaining('people'), findsNothing);
    });

    testWidgets('the audit counts only reviews of the text in the app', (
      tester,
    ) async {
      await start(tester);
      expect(find.text('0 of 2 reviewed'), findsOneWidget);
      expect(find.text('No reviewer is recorded yet.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      content.reviews = [
        ArticleReview(
          articleNo: '10',
          reviewer: 'Synthetic Reviewer',
          reviewedOn: DateTime(2026, 9, 14),
          textHash: articleTextHash(_article),
        ),
        // Of an older text.
        ArticleReview(
          articleNo: '14',
          reviewer: 'Synthetic Reviewer',
          reviewedOn: DateTime(2026, 9, 14),
          textHash: 'a' * 64,
        ),
      ];
      await start(tester);
      expect(find.text('1 of 2 reviewed'), findsOneWidget);
      expect(
        find.text(
          'Article 10: reviewed by ${isolated('Synthetic Reviewer')}, '
          '14 Sep 2026',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Article 14'), findsNothing);

      await tapText(tester, 'Record a review');
      await settle(tester);
      expect(find.text('STUB /admin/content'), findsOneWidget);
    });

    testWidgets('an audit that cannot be loaded denies no reviewer', (
      tester,
    ) async {
      content.loadError = StateError('Synthetic');
      await start(tester);
      expect(find.text('Article Summary Audit'), findsOneWidget);
      expect(find.text('No reviewer is recorded yet.'), findsNothing);
      expect(find.text('Could not load'), findsOneWidget);
    });

    testWidgets('the rules and the summary of the log are shown', (
      tester,
    ) async {
      await start(tester);
      expect(
        find.textContaining('Three or more reports flag a lawyer in red'),
        findsOneWidget,
      );
      for (final (label, count) in const [
        ('Approvals today', '3'),
        ('Rejections today', '2'),
        ('Suspensions this week', '1'),
      ]) {
        expect(
          find.descendant(
            of: find.ancestor(
              of: find.text(label),
              matching: find.byType(HaqFact),
            ),
            matching: find.text(count),
          ),
          findsOneWidget,
          reason: label,
        );
      }
    });
  });

  group('reason', () {
    for (final action in ['Suspend Lawyer', 'Dismiss']) {
      testWidgets('$action stays disabled until the reason is valid', (
        tester,
      ) async {
        repo.items = [_openReport()];
        await start(tester);
        await openAndWrite(tester, '', action);
        expect(enabled(tester, action), isFalse);

        await tester.enterText(find.byType(TextField), '   ');
        await tester.pump();
        expect(enabled(tester, action), isFalse);

        await tester.enterText(find.byType(TextField), 'Checked the fee');
        await tester.pump();
        expect(enabled(tester, action), isTrue);
      });
    }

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

      repo.items = [_closed];
      repo.holdAction!.complete();
      await transition(tester);

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Report dismissed.'), findsOneWidget);
      // The list and the activity list under it are read again.
      expect(repo.loads, 2);
      expect(activity.loads, 2);
      expect(find.text('0 Open'), findsOneWidget);
    });

    testWidgets('suspending names the lawyer and says what it does', (
      tester,
    ) async {
      repo.items = [_openReport()];
      await start(tester);
      await openAndWrite(tester, 'Asked for money', 'Suspend Lawyer');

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
        await openAndWrite(tester, 'Asked for money', 'Suspend Lawyer');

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
      await openAndWrite(tester, 'Same complaint', 'Suspend Lawyer');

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
      await openAndWrite(tester, 'Asked for money', 'Suspend Lawyer');
      await act(tester, 'Suspend Lawyer');

      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      expect(typed(tester), 'Asked for money');
      expect(enabled(tester, 'Suspend Lawyer'), isFalse);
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
      await openAndWrite(tester, 'Asked for money', 'Suspend Lawyer');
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

      await tester.tap(find.text('Dismiss'));
      await tester.tap(find.text('Dismiss'), warnIfMissed: false);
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
    // The list has no room for the reason, as in the design.
    expect(find.text('Rude behaviour'), findsNothing);
    await tapText(tester, 'Synthetic Lawyer B');
    await transition(tester);

    expect(find.textContaining('Rude behaviour'), findsOneWidget);
    expect(find.text('This report is closed.'), findsOneWidget);
    expect(inSheet('Dismiss'), findsNothing);
    expect(inSheet('Suspend Lawyer'), findsNothing);
  });

  testWidgets('the messages are shown in Urdu', (tester) async {
    repo
      ..items = [_openReport()]
      ..problem = ReportActionProblem.unconfirmed;
    await start(tester, locale: const Locale('ur'));

    expect(find.text('Synthetic Lawyer A'), findsOneWidget);
    await openAndWrite(tester, 'Asked for money', 'وکیل معطل کریں');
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
    await tapText(tester, 'خارج کریں');
    await transition(tester);

    final details = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.textContaining('Asked for extra payment'),
    );
    // The full stop follows the last word, on its right.
    expect(
      drawnLeft(tester, details, '.'),
      greaterThan(drawnLeft(tester, details, 'fee')),
    );
  });

  group('activity', () {
    AuditEvent event(String action, {String? reason}) => AuditEvent(
      id: action,
      action: action,
      targetType: 'lawyer',
      occurredAt: DateTime.utc(2026, 12, 20, 9),
      reason: reason,
    );

    testWidgets('each action of the server is said in words', (tester) async {
      // Every action the server writes to the audit log.
      activity.events = [
        event('lawyer_application_approve'),
        event('lawyer_application_reject'),
        event('lawyer_suspended', reason: 'Fee dispute'),
        event('lawyer_reinstated'),
        event('report_dismissed'),
        event('report_resolved_action_taken'),
        event('citizen_suspended'),
        event('citizen_reinstated'),
        event('citizen_suspended_again'),
        event('helpline_added'),
        event('helpline_changed'),
        event('helpline_removed'),
        event('article_review_recorded'),
        event('article_review_removed'),
      ];
      for (final (locale, labels) in const [
        (
          'en',
          [
            'Approved a lawyer application',
            'Rejected a lawyer application',
            'Suspended a lawyer: ',
            'Reinstated a lawyer',
            'Dismissed a report',
            'Took action on a report',
            'Suspended a citizen',
            'Reinstated a citizen',
            'A suspended citizen signed up again',
            'Added a helpline',
            'Changed a helpline',
            'Removed a helpline',
            'Recorded the review of an article',
            'Removed the review of an article',
          ],
        ),
        (
          'ur',
          [
            'وکیل کی ایک درخواست منظور کی',
            'وکیل کی ایک درخواست مسترد کی',
            'ایک وکیل کو معطل کیا',
            'ایک وکیل کو بحال کیا',
            'ایک رپورٹ خارج کی',
            'ایک رپورٹ پر کارروائی کی',
          ],
        ),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await start(tester, locale: Locale(locale));
        for (final label in labels) {
          expect(find.textContaining(label), findsOneWidget, reason: label);
        }
        expect(find.textContaining(isolated('Fee dispute')), findsOneWidget);
        expect(find.textContaining('_'), findsNothing);
      }
    });

    testWidgets('an empty log says so', (tester) async {
      await start(tester);
      expect(find.text('No recent activity.'), findsOneWidget);
    });

    testWidgets('a log that failed to load can be loaded again', (
      tester,
    ) async {
      activity.error = StateError('network');
      await start(tester);
      expect(
        find.text('Activity could not be loaded. Try again.'),
        findsOneWidget,
      );
      expect(find.text('No recent activity.'), findsNothing);

      activity
        ..error = null
        ..events = [event('lawyer_suspended')];
      await tapText(tester, 'Try again');
      expect(find.textContaining('Suspended a lawyer'), findsOneWidget);
    });
  });
}
