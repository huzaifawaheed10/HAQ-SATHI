import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:haqsathi/features/cases/data/case_progress_repository.dart';
import 'package:haqsathi/features/cases/domain/case_fee.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/cases/data/voice_note_repository.dart';
import 'package:haqsathi/features/cases/domain/voice_note.dart';
import 'package:haqsathi/features/cases/presentation/quick_case_update.dart';
import 'package:haqsathi/core/platform/voice.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../support/fake_voice.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class _Cases implements LawyerWorkRepository {
  List<LawyerWorkItem> items = const [];
  int loads = 0;

  @override
  SupabaseClient get client => throw UnimplementedError('Not used in tests');

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    loads++;
    return items;
  }
}

class _Progress implements CaseProgressRepository {
  /// Holds an action, as a slow network would.
  Completer<void>? hold;
  CaseActionProblem? problem;
  CaseActionProblem? prepareProblem;
  final moves = <(String lawyer, String id, CaseStage from)>[];
  final posts = <(String lawyer, String id, String body)>[];

  final payments = <(String lawyer, String id)>[];

  /// What a check finds; null means the server could not be read.
  CaseStage? stageNow;
  bool? posted;
  bool? paidNow;
  int checks = 0;

  /// The updates the server holds, newest first; null means that they cannot
  /// be read.
  List<SavedCaseUpdate>? saved = const [];
  final reads = <(String lawyer, String id)>[];
  final stops = <(String lawyer, String id)>[];
  bool? sharedNow;
  final reminders = <(String id, int? minutes)>[];

  @override
  Future<void> stopSharing(String lawyerId, String caseId) {
    stops.add((lawyerId, caseId));
    return _answer();
  }

  @override
  Future<bool> isShared(String lawyerId, String caseId) async {
    checks++;
    return sharedNow ??
        (throw const CaseActionFailure(CaseActionProblem.unconfirmed));
  }

  @override
  Future<void> setReminder(String lawyerId, String caseId, int? minutes) {
    reminders.add((caseId, minutes));
    return _answer();
  }

  Future<void> _answer() async {
    await hold?.future;
    if (problem case final problem?) throw CaseActionFailure(problem);
  }

  @override
  Future<void> moveToNextStage(String lawyerId, String caseId, CaseStage from) {
    moves.add((lawyerId, caseId, from));
    return _answer();
  }

  @override
  Future<CaseStage> stageOf(String lawyerId, String caseId) async {
    checks++;
    return stageNow ??
        (throw const CaseActionFailure(CaseActionProblem.unconfirmed));
  }

  @override
  Future<CaseUpdate> prepareUpdate(
    String lawyerId,
    String caseId,
    String body, {
    bool visible = false,
  }) async {
    if (prepareProblem case final problem?) throw CaseActionFailure(problem);
    return CaseUpdate(
      caseId: caseId,
      body: body.trim(),
      earlier: const {},
      visible: visible,
    );
  }

  @override
  Future<void> postUpdate(String lawyerId, CaseUpdate update) async {
    posts.add((lawyerId, update.caseId, update.body));
    await _answer();
    saved = [
      SavedCaseUpdate(
        body: update.body,
        postedAt: DateTime(2026, 12, 30, 9),
        visible: update.visible,
      ),
      ...?saved,
    ];
  }

  @override
  Future<bool> isPosted(String lawyerId, CaseUpdate update) async {
    checks++;
    return posted ??
        (throw const CaseActionFailure(CaseActionProblem.unconfirmed));
  }

  @override
  Future<void> markPaid(String lawyerId, String caseId) {
    payments.add((lawyerId, caseId));
    return _answer();
  }

  @override
  Future<bool> isPaid(String lawyerId, String caseId) async {
    checks++;
    return paidNow ??
        (throw const CaseActionFailure(CaseActionProblem.unconfirmed));
  }

  @override
  Future<List<SavedCaseUpdate>> savedUpdates(
    String lawyerId,
    String caseId,
  ) async {
    reads.add((lawyerId, caseId));
    await hold?.future;
    return saved ??
        (throw const CaseActionFailure(CaseActionProblem.unconfirmed));
  }
}

const _verifiedLawyer = AccountStatus(
  role: AccountRole.lawyer,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.verified,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

LawyerWorkItem _case(
  String stage, {
  bool shared = false,
  FeeStatus? fee,
  VoiceNote? voiceNote,
}) => LawyerWorkItem(
  voiceNote: voiceNote,
  id: shared ? 'c-shared' : 'c1',
  title: shared ? 'Synthetic shared case' : 'Synthetic case',
  status: stage,
  sharing: shared ? CaseSharing.shared : CaseSharing.private,
  feePaisa: fee == null || fee == FeeStatus.free ? 0 : 500000,
  feeStatus: fee,
);

void main() {
  late FakeCitizenSession auth;
  late _Cases cases;
  late _Progress progress;

  setUp(() {
    auth = FakeCitizenSession()..status = _verifiedLawyer;
    cases = _Cases()..items = [_case('filed')];
    progress = _Progress();
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) => pumpFeature(
    tester,
    screen: const LawyerWorkScreen(cases: true),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      lawyerWorkRepositoryProvider.overrideWithValue(cases),
      caseProgressRepositoryProvider.overrideWithValue(progress),
    ],
  );

  /// Long enough for a sheet, a dialog or a message to open or close. A
  /// progress bar never settles, so this does not wait for it.
  Future<void> transition(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Finder within(Type type, String text) =>
      find.descendant(of: find.byType(type), matching: find.text(text));
  Finder inDialog(String text) => within(AlertDialog, text);
  Finder inSheet(String text) => within(BottomSheet, text);
  Finder inForm(String text) => within(QuickCaseUpdate, text);

  bool enabled(WidgetTester tester, Finder label) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(
          of: label,
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      )
      .enabled;

  Future<void> press(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    await transition(tester);
  }

  /// Two taps before the screen has drawn an answer to the first, as on a slow
  /// phone.
  Future<void> pressTwice(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.tap(target, warnIfMissed: false);
    await transition(tester);
  }

  /// Opens the stage question and confirms it.
  Future<void> move(WidgetTester tester) async {
    await press(tester, find.text('Move to Hearing'));
    await press(tester, inDialog('Move'));
  }

  /// Opens the three dots of the case and chooses [item].
  Future<void> choose(WidgetTester tester, String item) async {
    await openMenu(tester);
    await press(tester, find.text(item));
  }

  /// Types [text] as an update.
  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
  }

  Future<void> post(WidgetTester tester, String text) async {
    await write(tester, text);
    await press(tester, inForm('Post Update'));
  }

  /// Opens another tab, which takes this screen down. Returns the way back.
  Future<Future<void> Function()> leaveScreen(WidgetTester tester) async {
    final router = GoRouter.of(tester.element(find.byType(EntryPage)));
    router.go(lawyerRequestsPath);
    await transition(tester);
    expect(find.byType(EntryPage), findsNothing);
    return () async {
      router.go('/');
      await transition(tester);
    };
  }

  String typed(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  group('case card', () {
    testWidgets('a shared case says so and can do the same', (tester) async {
      cases.items = [_case('filed', shared: true, fee: FeeStatus.unpaid)];
      await start(tester);

      for (final label in const ['Move to Hearing', 'Mark Paid']) {
        expect(enabled(tester, find.text(label)), isTrue, reason: label);
      }
      await openMenu(tester);
      for (final label in const [
        'View updates',
        'Stop sharing',
        'Report this person',
        'Block',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      await tester.tapAt(const Offset(5, 5));
      await transition(tester);

      await press(tester, find.text('Move to Hearing'));
      expect(
        inDialog('The client sees the new stage in their History.'),
        findsOneWidget,
      );
    });

    testWidgets('stopping to share gives the approved warning first', (
      tester,
    ) async {
      cases.items = [_case('filed', shared: true)];
      await start(tester);
      await choose(tester, 'Stop sharing');

      expect(inDialog('Stop sharing this case?'), findsOneWidget);
      expect(
        inDialog(
          'The client will keep the history and updates already shared and may have saved or copied them. No future case changes or updates will be shared.',
        ),
        findsOneWidget,
      );
      await press(tester, inDialog('Cancel'));
      expect(progress.stops, isEmpty);

      await choose(tester, 'Stop sharing');
      await press(tester, inDialog('Stop sharing'));
      expect(progress.stops, [('first', 'c-shared')]);
      expect(find.text('Sharing stopped.'), findsOneWidget);
    });

    testWidgets('an unconfirmed stop is checked, not assumed', (tester) async {
      cases.items = [_case('filed', shared: true)];
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await choose(tester, 'Stop sharing');
      await press(tester, inDialog('Stop sharing'));
      expect(find.text('Sharing stopped.'), findsNothing);

      progress.sharedNow = true;
      await press(tester, inDialog('Check case'));
      expect(
        inDialog('Not done. The case is still shared, so you can try again.'),
        findsOneWidget,
      );
      progress.sharedNow = false;
      await press(tester, inDialog('Stop sharing'));
      await press(tester, inDialog('Check case'));
      expect(find.text('Sharing stopped.'), findsOneWidget);
    });

    testWidgets('after sharing has stopped there is nothing to stop', (
      tester,
    ) async {
      cases.items = const [
        LawyerWorkItem(
          id: 'c1',
          title: 'Synthetic case',
          status: 'filed',
          sharing: CaseSharing.stopped,
        ),
      ];
      await start(tester);

      expect(
        find.text(
          'Sharing was stopped. The client keeps what was shared before.',
        ),
        findsOneWidget,
      );
      expect(inForm('Notify client automatically'), findsNothing);
      expect(inForm('Only you can see this update.'), findsOneWidget);
      await openMenu(tester);
      expect(find.text('Stop sharing'), findsNothing);
    });

    testWidgets('an update reaches the client unless it is switched off', (
      tester,
    ) async {
      cases.items = [_case('filed', shared: true)];
      await start(tester);

      await press(tester, inForm('Notify client automatically'));
      expect(inForm('Only you can see this update.'), findsOneWidget);
      await post(tester, 'Synthetic private note.');
      expect(progress.saved!.first.visible, isFalse);

      await write(tester, 'Synthetic news.');
      expect(inForm('Only you can see this update.'), findsNothing);
      await press(tester, inForm('Post Update'));
      expect(progress.saved!.first.visible, isTrue);

      await choose(tester, 'View updates');
      expect(inSheet('Visible to client'), findsOneWidget);
    });

    // What case_stage_progress on the server and the design say. The client
    // reads the server's figure in History.
    for (final (stage, percent) in const [
      ('filed', 0),
      ('hearing', 20),
      ('evidence', 40),
      ('arguments', 60),
      ('judgment', 80),
      ('closed', 100),
    ]) {
      testWidgets('the progress at $stage is the one the client sees', (
        tester,
      ) async {
        cases.items = [_case(stage)];
        await start(tester);

        expect(find.text('$percent%'), findsOneWidget);
        expect(tester.widget<HaqBar>(find.byType(HaqBar)).part, percent / 100);
      });
    }

    testWidgets('a private case offers its next stage and an update', (
      tester,
    ) async {
      cases.items = [_case('evidence')];
      await start(tester);

      expect(enabled(tester, find.text('Move to Arguments')), isTrue);
      expect(find.byType(QuickCaseUpdate), findsOneWidget);
      expect(find.text('Not connected yet'), findsNothing);
      expect(find.textContaining('Voice note'), findsNothing);
      await openMenu(tester);
      expect(find.text('View updates'), findsOneWidget);
      // Nobody but the lawyer has to do with this case.
      for (final label in const [
        'Stop sharing',
        'Add a voice note',
        'Report this person',
        'Block',
      ]) {
        expect(find.text(label), findsNothing, reason: label);
      }
    });

    testWidgets('a closed private case can only be read', (tester) async {
      cases.items = [_case('closed')];
      await start(tester);

      expect(find.textContaining('Move to'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(
        find.text('This case is closed, so no more updates can be added.'),
        findsOneWidget,
      );
      await openMenu(tester);
      expect(find.text('View updates'), findsOneWidget);
    });

    testWidgets('it tells the client, the court, the day and the stage', (
      tester,
    ) async {
      final now = DateTime.now();
      cases.items = [
        LawyerWorkItem(
          id: 'c1',
          title: 'Synthetic case',
          status: 'hearing',
          clientName: 'Synthetic Client',
          court: 'Synthetic Court',
          hearingAt: DateTime(now.year, now.month, now.day + 1, 14),
        ),
        // One that has begun today, and stays on its card.
        LawyerWorkItem(
          id: 'c2',
          title: 'Second case',
          status: 'filed',
          hearingAt: DateTime(now.year, now.month, now.day),
        ),
      ];
      await start(tester);
      expect(
        find.text(
          'Client: ${isolated('Synthetic Client')}\u00A0· '
          '${isolated('Synthetic Court')}',
        ),
        findsOneWidget,
      );
      // The next hearing of all stands at the top of the page.
      expect(find.text('Tomorrow,\n2:00\u00A0PM'), findsOneWidget);
      expect(
        find.widgetWithText(HaqChip, 'Today 12:00\u00A0AM'),
        findsOneWidget,
      );
      expect(find.text('Stage: Hearing (2\u00A0of\u00A06)'), findsOneWidget);
    });
  });

  group('voice note', () {
    late FakeVoice voice;
    late FakeVoiceNotes notes;
    setUp(() {
      voice = FakeVoice();
      notes = FakeVoiceNotes();
    });
    Future<void> open(WidgetTester tester, {VoiceNote? note}) {
      cases.items = [_case('filed', shared: true, voiceNote: note)];
      return pumpFeature(
        tester,
        screen: const LawyerWorkScreen(cases: true),
        overrides: [
          ...signedInOverrides(auth),
          lawyerWorkRepositoryProvider.overrideWithValue(cases),
          caseProgressRepositoryProvider.overrideWithValue(progress),
          phoneVoiceProvider.overrideWithValue(voice),
          voiceNoteRepositoryProvider.overrideWithValue(notes),
        ],
      );
    }

    testWidgets('it is recorded and shared from the menu', (tester) async {
      await open(tester);
      await choose(tester, 'Add a voice note');
      expect(enabled(tester, inSheet('Share with the client')), isFalse);
      await press(tester, find.byTooltip('Start recording'));
      await press(tester, find.byTooltip('Stop recording'));

      notes.problem = VoiceNoteProblem.notDone;
      await press(tester, inSheet('Share with the client'));
      expect(
        inSheet('Not done. Check your connection and try again.'),
        findsOneWidget,
      );
      notes.problem = null;
      await press(tester, inSheet('Share with the client'));
      expect(find.byType(BottomSheet), findsNothing);
      expect(notes.saved.single.$1, 'c-shared');
      expect(cases.loads, 2);
    });

    testWidgets('it is played on the card and removed from the menu', (
      tester,
    ) async {
      await open(tester, note: const VoiceNote('l1/c1/a.m4a', 24));
      expect(
        find.text('Voice note for the client\u00A0· 0:24'),
        findsOneWidget,
      );
      expect(find.text('Shared'), findsOneWidget);
      await press(tester, find.byTooltip('Play'));
      expect(voice.played, hasLength(1));

      await choose(tester, 'Remove the voice note');
      expect(inDialog('The client can no longer play it.'), findsOneWidget);
      await press(tester, inDialog('Remove'));
      expect(notes.removed, ['c-shared']);
      expect(cases.loads, 2);
    });
  });

  group('next stage', () {
    testWidgets('it is moved only after a confirmation that names both', (
      tester,
    ) async {
      await start(tester);
      await pressTwice(tester, find.text('Move to Hearing'));

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(inDialog(isolated('Synthetic case')), findsOneWidget);
      expect(
        inDialog(
          'This case moves from Filed to Hearing. A stage cannot be moved back.',
        ),
        findsOneWidget,
      );
      // The second tap must not also close the page under the question.
      await pressTwice(tester, inDialog('Cancel'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(EntryPage), findsOneWidget);
      expect(progress.moves, isEmpty);
      expect(cases.loads, 1);
    });

    testWidgets('closing a case says that it is the end of it', (tester) async {
      cases.items = [_case('judgment')];
      await start(tester);
      await press(tester, find.text('Close case'));

      expect(inDialog('Close this case?'), findsOneWidget);
      expect(
        inDialog(
          'Closing marks the case as done, and no more updates can be added.',
        ),
        findsOneWidget,
      );
      await press(tester, inDialog('Close case'));
      expect(progress.moves, [('first', 'c1', CaseStage.judgment)]);
      expect(find.text('Case closed.'), findsOneWidget);
    });

    testWidgets('success shows only once the server confirms', (tester) async {
      progress.hold = Completer<void>();
      await start(tester);
      await press(tester, find.text('Move to Hearing'));
      await pressTwice(tester, inDialog('Move'));

      expect(progress.moves, [('first', 'c1', CaseStage.filed)]);
      expect(find.text('Case moved to Hearing.'), findsNothing);
      expect(cases.loads, 1);
      expect(enabled(tester, inDialog('Cancel')), isFalse);
      // It cannot be left either, so the answer is not missed.
      await tester.binding.handlePopRoute();
      await tester.tapAt(const Offset(20, 20));
      await transition(tester);
      expect(find.byType(AlertDialog), findsOneWidget);

      cases.items = [_case('hearing')];
      progress.hold!.complete();
      await transition(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Case moved to Hearing.'), findsOneWidget);
      expect(cases.loads, 2);
      expect(find.text('Stage: Hearing (2\u00A0of\u00A06)'), findsOneWidget);
    });

    testWidgets('a refusal says not done and can be tried again', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.notDone;
      await start(tester);
      await move(tester);

      expect(
        find.text('Not done. The stage was not changed. Try again.'),
        findsOneWidget,
      );
      expect(cases.loads, 1);

      progress.problem = null;
      await press(tester, inDialog('Move'));
      expect(progress.moves, hasLength(2));
      expect(find.text('Case moved to Hearing.'), findsOneWidget);
    });

    testWidgets('an unconfirmed move has to be checked before another try', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await move(tester);

      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      expect(enabled(tester, inDialog('Move')), isFalse);

      // The first check gets no answer: still blocked.
      await press(tester, inDialog('Check case'));
      expect(find.textContaining('Still could not confirm.'), findsOneWidget);
      expect(enabled(tester, inDialog('Move')), isFalse);

      progress.stageNow = CaseStage.filed;
      await press(tester, inDialog('Check case'));
      expect(
        find.text(
          'Not done. The case is still at Filed, so you can try again.',
        ),
        findsOneWidget,
      );
      expect(enabled(tester, inDialog('Move')), isTrue);
      expect(progress.moves, hasLength(1));
      expect(progress.checks, 2);
    });

    testWidgets('a check that finds the case moved reports success', (
      tester,
    ) async {
      progress
        ..problem = CaseActionProblem.unconfirmed
        ..stageNow = CaseStage.hearing;
      await start(tester);
      await move(tester);
      await press(tester, inDialog('Check case'));

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Case moved to Hearing.'), findsOneWidget);
      expect(progress.moves, hasLength(1));
      expect(cases.loads, 2);
    });

    testWidgets('leaving an unconfirmed move reloads the list', (tester) async {
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await move(tester);
      await press(tester, inDialog('Back to cases'));

      expect(find.byType(AlertDialog), findsNothing);
      expect(cases.loads, 2);
    });

    testWidgets('a case that changed elsewhere is reloaded, not moved', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.outdated;
      await start(tester);
      await move(tester);

      expect(
        find.textContaining('Not done. This case has changed'),
        findsOneWidget,
      );
      expect(inDialog('Move'), findsNothing);
      expect(cases.loads, 2);

      await press(tester, inDialog('Back to cases'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(cases.loads, 2);
    });
  });

  group('fee', () {
    setUp(() => cases.items = [_case('filed', fee: FeeStatus.unpaid)]);

    /// Opens the payment question and confirms it.
    /// The fee of a case, with what became of it at the end of the row.
    Finder feeLine(String fee, String status) => find.byWidgetPredicate(
      (widget) =>
          widget is HaqFact && widget.label == fee && widget.value == status,
    );

    Future<void> pay(WidgetTester tester) async {
      await press(tester, find.text('Mark Paid'));
      await press(tester, inDialog('Mark Paid'));
    }

    testWidgets('only an unpaid fee can be marked as paid', (tester) async {
      for (final (stage, fee, line, status) in [
        ('filed', FeeStatus.unpaid, 'Fee: Rs.\u00A05,000', 'Unpaid'),
        // A client can pay after the case has ended.
        ('closed', FeeStatus.unpaid, 'Fee: Rs.\u00A05,000', 'Unpaid'),
        ('filed', FeeStatus.paid, 'Fee: Rs.\u00A05,000', 'Paid'),
        ('filed', FeeStatus.free, 'Fee:', 'Free'),
      ]) {
        cases.items = [_case(stage, fee: fee)];
        await start(tester);

        expect(feeLine(line, status), findsOneWidget);
        expect(
          find.text('Mark Paid'),
          fee == FeeStatus.unpaid ? findsOneWidget : findsNothing,
          reason: status,
        );
        expect(find.text('Fee and payment'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('it is recorded only after a confirmation of the amount', (
      tester,
    ) async {
      await start(tester);
      await pressTwice(tester, find.text('Mark Paid'));

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(inDialog('Mark this fee as paid?'), findsOneWidget);
      expect(inDialog(isolated('Synthetic case')), findsOneWidget);
      expect(
        inDialog(
          'Rs.\u00A05,000 will be recorded as received. This cannot be undone.',
        ),
        findsOneWidget,
      );
      await pressTwice(tester, inDialog('Cancel'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(EntryPage), findsOneWidget);
      expect(progress.payments, isEmpty);
      expect(cases.loads, 1);
    });

    testWidgets('success shows only once the server confirms', (tester) async {
      progress.hold = Completer<void>();
      await start(tester);
      await press(tester, find.text('Mark Paid'));
      await pressTwice(tester, inDialog('Mark Paid'));

      expect(progress.payments, [('first', 'c1')]);
      expect(find.text('Fee marked as paid.'), findsNothing);
      expect(enabled(tester, inDialog('Cancel')), isFalse);
      await tester.binding.handlePopRoute();
      await tester.tapAt(const Offset(20, 20));
      await transition(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(cases.loads, 1);

      cases.items = [_case('filed', fee: FeeStatus.paid)];
      progress.hold!.complete();
      await transition(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Fee marked as paid.'), findsOneWidget);
      expect(cases.loads, 2);
      expect(feeLine('Fee: Rs.\u00A05,000', 'Paid'), findsOneWidget);
    });

    testWidgets('a refusal says not done and can be tried again', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.notDone;
      await start(tester);
      await pay(tester);

      expect(
        find.text('Not done. The payment was not recorded. Try again.'),
        findsOneWidget,
      );
      expect(cases.loads, 1);

      progress.problem = null;
      await press(tester, inDialog('Mark Paid'));
      expect(progress.payments, hasLength(2));
      expect(find.text('Fee marked as paid.'), findsOneWidget);
    });

    testWidgets('an unconfirmed payment has to be checked before another try', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await pay(tester);

      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      expect(enabled(tester, inDialog('Mark Paid')), isFalse);

      // The first check gets no answer: still blocked.
      await press(tester, inDialog('Check case'));
      expect(find.textContaining('Still could not confirm.'), findsOneWidget);
      expect(enabled(tester, inDialog('Mark Paid')), isFalse);

      progress.paidNow = false;
      await press(tester, inDialog('Check case'));
      expect(
        find.text('Not done. The fee is still unpaid, so you can try again.'),
        findsOneWidget,
      );
      expect(enabled(tester, inDialog('Mark Paid')), isTrue);
      expect(progress.payments, hasLength(1));
      expect(progress.checks, 2);
    });

    testWidgets('a check that finds the fee paid reports success', (
      tester,
    ) async {
      progress
        ..problem = CaseActionProblem.unconfirmed
        ..paidNow = true;
      await start(tester);
      await pay(tester);
      await press(tester, inDialog('Check case'));

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Fee marked as paid.'), findsOneWidget);
      expect(progress.payments, hasLength(1));
      expect(cases.loads, 2);
    });

    testWidgets('leaving an unconfirmed payment reloads the list', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await pay(tester);
      await press(tester, inDialog('Close'));

      expect(find.byType(AlertDialog), findsNothing);
      expect(cases.loads, 2);
    });

    testWidgets('a fee that was already paid is reloaded, not recorded', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.outdated;
      await start(tester);
      await pay(tester);

      expect(
        find.text('Not done. This fee was already marked as paid.'),
        findsOneWidget,
      );
      expect(inDialog('Mark Paid'), findsNothing);
      expect(cases.loads, 2);

      await press(tester, inDialog('Close'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(cases.loads, 2);
    });

    testWidgets('it reads in Urdu, with the amount in one piece', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester, locale: const Locale('ur'));

      final line = find.textContaining('فیس: ');
      final drawn = [
        for (final part in ['Rs.', '5,', '000']) drawnLeft(tester, line, part),
      ];
      expect(drawn, [...drawn]..sort());
      // The status follows the amount, so in Urdu it is on its left.
      expect(
        tester.getRect(find.text('غیر ادا شدہ')).right,
        lessThan(tester.getRect(line).left),
      );

      tester.view.physicalSize = const Size(720, 1650);
      tester.view.devicePixelRatio = 2;
      await tester.pump();

      await press(tester, find.text('ادائیگی درج کریں'));
      await press(tester, inDialog('ادائیگی درج کریں'));
      expect(find.textContaining('تصدیق نہیں ہو سکی۔'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('quick update', () {
    testWidgets('it is for the case that is chosen', (tester) async {
      cases.items = [
        _case('filed'),
        const LawyerWorkItem(id: 'c2', title: 'Second case', status: 'hearing'),
        const LawyerWorkItem(id: 'c3', title: 'Closed one', status: 'closed'),
      ];
      await start(tester);
      await press(tester, find.byType(DropdownButtonFormField<String>));
      expect(find.text(isolated('Closed one')), findsOneWidget);
      await press(tester, find.text(isolated('Second case')).last);
      await post(tester, 'Adjourned');
      expect(progress.posts, [('first', 'c2', 'Adjourned')]);
    });

    testWidgets('a half written one outlives an action on the card', (
      tester,
    ) async {
      await start(tester);
      await write(tester, 'Half written');
      await move(tester);
      expect(cases.loads, 2);
      expect(typed(tester), 'Half written');
    });

    testWidgets('it can be posted once it has a valid text', (tester) async {
      await start(tester);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(enabled(tester, inForm('Post Update')), isFalse);
      expect(
        find.text(
          'Only you can see this. The case is not shared with a client.',
        ),
        findsOneWidget,
      );

      // 2100 letters with an accent each: the server counts 4200.
      await tester.enterText(find.byType(TextField), 'e\u0301' * 2100);
      await tester.pump();
      expect(enabled(tester, inForm('Post Update')), isFalse);
      expect(
        find.text('Keep the update within 4000 characters.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'Adjourned');
      await tester.pump();
      expect(enabled(tester, inForm('Post Update')), isTrue);
    });

    testWidgets('success shows only once the server confirms', (tester) async {
      progress.hold = Completer<void>();
      await start(tester);
      await write(tester, '  Adjourned to 12 Dec ');
      await pressTwice(tester, inForm('Post Update'));

      expect(progress.posts, [('first', 'c1', 'Adjourned to 12 Dec')]);
      expect(find.text('Update saved.'), findsNothing);
      expect(cases.loads, 1);
      // It cannot be left either, so the answer is not missed.
      await tester.binding.handlePopRoute();
      await transition(tester);
      expect(find.byType(QuickCaseUpdate), findsOneWidget);

      progress.hold!.complete();
      await transition(tester);
      expect(find.text('Update saved.'), findsOneWidget);
      expect(cases.loads, 2);

      // The next update starts empty.
      expect(typed(tester), isEmpty);
    });

    testWidgets('a refusal says not done and keeps the text', (tester) async {
      progress.prepareProblem = CaseActionProblem.notDone;
      await start(tester);
      await post(tester, 'Adjourned');

      expect(
        find.textContaining('Not done. The update was not saved'),
        findsOneWidget,
      );
      expect(typed(tester), 'Adjourned');
      expect(progress.posts, isEmpty);

      progress
        ..prepareProblem = null
        ..problem = CaseActionProblem.notDone;
      await press(tester, inForm('Post Update'));
      expect(typed(tester), 'Adjourned');
      expect(progress.posts, hasLength(1));

      progress.problem = null;
      await press(tester, inForm('Post Update'));
      expect(find.text('Update saved.'), findsOneWidget);
    });

    testWidgets('an unconfirmed update has to be checked before another try', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await post(tester, 'Adjourned');

      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      expect(enabled(tester, inForm('Post Update')), isFalse);
      // The check looks for this text, so it cannot be edited meanwhile.
      expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);

      await press(tester, inForm('Check case'));
      expect(find.textContaining('Still could not confirm.'), findsOneWidget);
      expect(enabled(tester, inForm('Post Update')), isFalse);

      progress.posted = false;
      await press(tester, inForm('Check case'));
      expect(
        find.text(
          'Not done. The update was not saved, so you can post it again.',
        ),
        findsOneWidget,
      );
      expect(typed(tester), 'Adjourned');
      expect(enabled(tester, inForm('Post Update')), isTrue);
      expect(progress.posts, hasLength(1));
    });

    testWidgets('a check that finds the update saved reports success', (
      tester,
    ) async {
      progress
        ..problem = CaseActionProblem.unconfirmed
        ..posted = true;
      await start(tester);
      await post(tester, 'Adjourned');
      await press(tester, inForm('Check case'));

      expect(find.text('Update saved.'), findsOneWidget);
      expect(progress.posts, hasLength(1));
    });

    testWidgets('leaving does not skip the check', (tester) async {
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await post(tester, 'Adjourned');

      final comeBack = await leaveScreen(tester);
      await comeBack();

      expect(typed(tester), 'Adjourned');
      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      expect(enabled(tester, inForm('Post Update')), isFalse);

      progress.posted = true;
      await press(tester, inForm('Check case'));
      expect(find.text('Update saved.'), findsOneWidget);
      expect(progress.posts, hasLength(1));

      // Settled: the next update starts empty.
      expect(typed(tester), isEmpty);
    });

    for (final (name, problem, kept) in [
      ('a confirmed', null, ''),
      ('an unconfirmed', CaseActionProblem.unconfirmed, 'Adjourned'),
    ]) {
      testWidgets('$name answer counts even when the screen is gone', (
        tester,
      ) async {
        progress
          ..hold = Completer<void>()
          ..problem = problem;
        await start(tester);
        await post(tester, 'Adjourned');
        final comeBack = await leaveScreen(tester);
        progress.hold!.complete();
        await comeBack();

        expect(typed(tester), kept);
        expect(progress.posts, hasLength(1));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a case closed elsewhere takes no update', (tester) async {
      progress.problem = CaseActionProblem.outdated;
      await start(tester);
      cases.items = [_case('closed')];
      await post(tester, 'Adjourned');

      expect(
        find.text(
          'Not done. This case is closed now, so no update can be added.',
        ),
        findsOneWidget,
      );
      expect(typed(tester), 'Adjourned');
      expect(inForm('Post Update'), findsNothing);
      expect(cases.loads, 2);

      await press(tester, inForm('Close'));
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(EntryPage), findsOneWidget);
    });

    testWidgets('the button stays above the keyboard', (tester) async {
      await start(tester);
      tester.view.physicalSize = const Size(720, 1650);
      tester.view.devicePixelRatio = 2;
      tester.view.viewInsets = const FakeViewPadding(bottom: 560);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      await write(tester, 'Adjourned');
      // The page moves up with the keyboard.
      await tester.pumpAndSettle();

      expect(
        tester.getRect(inForm('Post Update')).bottom,
        lessThanOrEqualTo((1650 - 560) / 2),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('saved updates', () {
    final newer = SavedCaseUpdate(
      body: 'Judge asked for the deed.',
      postedAt: DateTime(2026, 12, 28, 17, 48),
    );
    final older = SavedCaseUpdate(
      body: 'Papers filed.',
      postedAt: DateTime(2026, 12, 9, 10),
    );

    Future<void> open(WidgetTester tester) => choose(tester, 'View updates');

    Future<void> goBack(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await transition(tester);
      expect(find.byType(BottomSheet), findsNothing);
    }

    /// Every text in the sheet, without the invisible direction marks.
    List<String> shown(WidgetTester tester) => [
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Text),
        ),
      ))
        text.data!.replaceAll(RegExp('[\u2066-\u2069]'), ''),
    ];

    final sheetBar = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(LinearProgressIndicator),
    );
    final sheetList = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(Scrollable),
    );

    testWidgets('open from the card, newest first, each with its date', (
      tester,
    ) async {
      progress.saved = [newer, older];
      await start(tester);
      await choose(tester, 'View updates');

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(progress.reads, [('first', 'c1')]);
      expect(shown(tester), [
        'Case updates',
        'Synthetic case',
        '28 Dec 2026, 5:48\u00A0PM',
        'Judge asked for the deed.',
        '9 Dec 2026, 10:00\u00A0AM',
        'Papers filed.',
      ]);
    });

    testWidgets('a progress bar shows until they arrive', (tester) async {
      progress.hold = Completer<void>();
      await start(tester);
      await open(tester);
      expect(sheetBar, findsOneWidget);
      expect(shown(tester), ['Case updates', 'Synthetic case']);

      progress.hold!.complete();
      await transition(tester);
      expect(sheetBar, findsNothing);
      expect(shown(tester).skip(2), ['No updates yet.']);
    });

    testWidgets('updates that cannot load offer Try again', (tester) async {
      progress.saved = null;
      await start(tester);
      await open(tester);
      expect(shown(tester).skip(2), [
        'Unable to load. Please try again.',
        'Try again',
      ]);
      expect(sheetBar, findsNothing);

      progress
        ..saved = [older]
        ..hold = Completer<void>();
      await press(tester, inSheet('Try again'));
      expect(sheetBar, findsOneWidget);
      expect(shown(tester), hasLength(2));

      progress.hold!.complete();
      await transition(tester);
      expect(shown(tester).skip(2), [
        '9 Dec 2026, 10:00\u00A0AM',
        'Papers filed.',
      ]);
      expect(progress.reads, hasLength(2));
    });

    testWidgets('a new update is listed only once the server has it', (
      tester,
    ) async {
      progress
        ..saved = [older]
        ..problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await post(tester, 'Adjourned');
      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      await goBack(tester);
      await open(tester);
      expect(shown(tester).skip(2), [
        '9 Dec 2026, 10:00\u00A0AM',
        'Papers filed.',
      ]);
      await goBack(tester);

      progress
        ..problem = null
        ..posted = false;
      await press(tester, inForm('Check case'));
      await press(tester, inForm('Post Update'));
      expect(find.text('Update saved.'), findsOneWidget);
      await open(tester);
      expect(shown(tester).skip(2), [
        '30 Dec 2026, 9:00\u00A0AM',
        'Adjourned',
        '9 Dec 2026, 10:00\u00A0AM',
        'Papers filed.',
      ]);
    });

    testWidgets('a full list says that it shows the newest ones', (
      tester,
    ) async {
      for (final (count, note) in [(99, findsNothing), (100, findsOneWidget)]) {
        progress.saved = [
          for (var i = 1; i <= count; i++)
            SavedCaseUpdate(body: 'Update $i.', postedAt: DateTime(2026)),
        ];
        await start(tester);
        await open(tester);
        await tester.scrollUntilVisible(
          find.textContaining('Update $count.'),
          500,
          scrollable: sheetList,
        );
        await tester.drag(sheetList, const Offset(0, -500));
        await transition(tester);

        expect(find.textContaining('Update $count.'), findsOneWidget);
        expect(inSheet('This list shows the newest 100 updates.'), note);

        // It fills the screen, so the handle is what is left to close it with.
        final sheet = tester.getRect(find.byType(BottomSheet));
        expect(sheet.top, 0);
        await tester.flingFrom(
          sheet.topCenter + const Offset(0, 24),
          const Offset(0, 500),
          2000,
        );
        await transition(tester);
        expect(find.byType(BottomSheet), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a short list is closed by dragging it down', (tester) async {
      progress.saved = [older];
      await start(tester);
      await open(tester);
      await tester.drag(
        find.textContaining('Papers filed.'),
        const Offset(0, 300),
      );
      await transition(tester);

      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('dates and texts keep their reading direction', (tester) async {
      progress.saved = [
        SavedCaseUpdate(
          body: 'Judge asked for proof?\nBring the deed.',
          postedAt: DateTime(2026, 12, 28, 10),
        ),
      ];
      for (final (locale, button) in [
        ('en', 'View updates'),
        ('ur', 'اپڈیٹس دیکھیں'),
      ]) {
        await start(tester, locale: Locale(locale));
        await choose(tester, button);

        final date = [
          for (final part in ['28', 'Dec', '2026', '10:00', 'AM'])
            drawnLeft(tester, find.textContaining('Dec 2026'), part),
        ];
        expect(date, [...date]..sort(), reason: 'date in $locale');
        final text = find.textContaining('Bring the deed');
        for (final (word, mark) in [('proof', '?'), ('deed', '.')]) {
          expect(
            drawnLeft(tester, text, mark),
            greaterThan(drawnLeft(tester, text, word)),
            reason: '"$mark" in $locale',
          );
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('they fit a small phone on its side with large text', (
      tester,
    ) async {
      cases.items = [
        LawyerWorkItem(id: 'c1', title: 'Long title ' * 18, status: 'filed'),
      ];
      progress.saved = [newer, older];
      await start(tester, locale: const Locale('ur'));
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pump();
      await tester.scrollUntilVisible(
        find.byType(HaqMenu),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await choose(tester, 'اپڈیٹس دیکھیں');

      final last = find.textContaining('Papers filed.');
      await tester.scrollUntilVisible(last, 100, scrollable: sheetList);
      await tester.pump();
      expect(tester.getRect(last).bottom, lessThanOrEqualTo(360));
      expect(tester.takeException(), isNull);
    });
  });

  group('an unconfirmed update', () {
    const update = CaseUpdate(caseId: 'c1', body: 'Adjourned', earlier: {});
    late ProviderContainer container;

    Map<String, CaseUpdate> kept() =>
        container.read(unconfirmedCaseUpdatesProvider);

    setUp(() async {
      container = auth.container(FakeProfiles());
      container.listen(authenticationControllerProvider, (_, _) {});
      await pumpEventQueue();
      container
          .read(unconfirmedCaseUpdatesProvider.notifier)
          .add('first', update);
      expect(kept(), {'c1': update});
    });

    test('is kept when the connection is weak', () async {
      auth.events.addError(Exception('Synthetic network failure'));
      await pumpEventQueue();
      expect(
        container.read(authenticationControllerProvider),
        isA<AuthenticationAuthenticated>(),
      );
      expect(kept(), {'c1': update});
    });

    test('is kept until the same person signs in again', () async {
      auth.events.add(const AuthenticationEvent.sessionExpired());
      await pumpEventQueue();
      expect(
        container.read(authenticationControllerProvider),
        isA<AuthenticationRecoverableFailure>(),
      );
      expect(kept(), {'c1': update});

      auth.switchTo('first');
      await pumpEventQueue();
      expect(kept(), {'c1': update});
    });

    test('is dropped on sign-out', () async {
      auth.events.add(const AuthenticationEvent.signedOut());
      await pumpEventQueue();
      expect(kept(), isEmpty);
    });

    test('is dropped for another account', () async {
      auth.switchTo('second');
      await pumpEventQueue();
      expect(kept(), isEmpty);
    });
  });

  testWidgets('the actions are shown in Urdu', (tester) async {
    progress.problem = CaseActionProblem.unconfirmed;
    await start(tester, locale: const Locale('ur'));
    // The size of a small phone, where long Urdu lines have the least room.
    tester.view.physicalSize = const Size(720, 1650);
    tester.view.devicePixelRatio = 2;
    await tester.pump();

    await press(tester, find.text('سماعت کے مرحلے میں لے جائیں'));
    await press(tester, inDialog('منتقل کریں'));
    expect(find.textContaining('تصدیق نہیں ہو سکی۔'), findsOneWidget);
    await press(tester, inDialog('مقدمات پر واپس جائیں'));

    expect(inForm('اپڈیٹ شامل کریں'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
