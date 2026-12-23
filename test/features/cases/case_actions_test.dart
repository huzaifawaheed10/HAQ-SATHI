import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:haqsathi/features/cases/data/case_progress_repository.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/cases/presentation/case_actions.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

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

  /// What a check finds; null means the server could not be read.
  CaseStage? stageNow;
  bool? posted;
  int checks = 0;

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
    String body,
  ) async {
    if (prepareProblem case final problem?) throw CaseActionFailure(problem);
    return CaseUpdate(caseId: caseId, body: body.trim(), earlier: const {});
  }

  @override
  Future<void> postUpdate(String lawyerId, CaseUpdate update) {
    posts.add((lawyerId, update.caseId, update.body));
    return _answer();
  }

  @override
  Future<bool> isPosted(String lawyerId, CaseUpdate update) async {
    checks++;
    return posted ??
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

LawyerWorkItem _case(String stage, {bool shared = false}) => LawyerWorkItem(
  id: shared ? 'c-shared' : 'c1',
  title: shared ? 'Synthetic shared case' : 'Synthetic case',
  status: stage,
  hasShare: shared,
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
    await press(tester, find.text('Move to next stage: Hearing'));
    await press(tester, inDialog('Move'));
  }

  /// Opens the update sheet and types [text].
  Future<void> write(WidgetTester tester, String text) async {
    await press(tester, find.text('Quick case update'));
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
  }

  Future<void> post(WidgetTester tester, String text) async {
    await write(tester, text);
    await press(tester, inSheet('Post Update'));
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
    testWidgets('a shared case keeps its card and has nothing to press', (
      tester,
    ) async {
      cases.items = [_case('filed', shared: true)];
      await start(tester);

      final card = find.ancestor(
        of: find.text('Synthetic shared case'),
        matching: find.byType(EntryCard),
      );
      expect(
        [
          for (final text in tester.widgetList<Text>(
            find.descendant(of: card, matching: find.byType(Text)),
          ))
            text.data,
        ],
        [
          'Synthetic shared case',
          'Stage: Filed (1 of 6)',
          'Stage-based progress: 17%',
          'Shared with the client. Changes are not available yet.',
          for (final label in [
            'Move to next stage',
            'Quick case update',
            'Voice note',
            'Fee and payment',
            'Reminder',
          ]) ...[label, 'Not connected yet'],
        ],
      );
      expect(
        find.descendant(
          of: card,
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
        findsNothing,
      );
    });

    testWidgets('a private case offers its next stage and an update', (
      tester,
    ) async {
      cases.items = [_case('evidence')];
      await start(tester);

      expect(
        enabled(tester, find.text('Move to next stage: Arguments')),
        isTrue,
      );
      expect(enabled(tester, find.text('Quick case update')), isTrue);
      // Voice note, fee, reminder and the hearings list are still not there.
      expect(find.text('Not connected yet'), findsNWidgets(4));
    });

    testWidgets('a closed private case offers nothing more', (tester) async {
      cases.items = [_case('closed')];
      await start(tester);

      expect(find.textContaining('Move to next stage'), findsNothing);
      expect(find.text('Quick case update'), findsNothing);
      expect(
        find.text('This case is closed, so no more updates can be added.'),
        findsOneWidget,
      );
    });
  });

  group('next stage', () {
    testWidgets('it is moved only after a confirmation that names both', (
      tester,
    ) async {
      await start(tester);
      await pressTwice(tester, find.text('Move to next stage: Hearing'));

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(inDialog('Synthetic case'), findsOneWidget);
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
      await press(tester, find.text('Move to next stage: Closed'));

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
      await press(tester, find.text('Move to next stage: Hearing'));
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
      expect(find.text('Stage: Hearing (2 of 6)'), findsOneWidget);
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

  group('quick update', () {
    testWidgets('it can be posted once it has a valid text', (tester) async {
      await start(tester);
      await pressTwice(tester, find.text('Quick case update'));
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(enabled(tester, inSheet('Post Update')), isFalse);
      expect(
        find.text(
          'Only you can see this. The case is not shared with a client.',
        ),
        findsOneWidget,
      );

      // 2100 letters with an accent each: the server counts 4200.
      await tester.enterText(find.byType(TextField), 'e\u0301' * 2100);
      await tester.pump();
      expect(enabled(tester, inSheet('Post Update')), isFalse);
      expect(
        find.text('Keep the update within 4000 characters.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'Adjourned');
      await tester.pump();
      expect(enabled(tester, inSheet('Post Update')), isTrue);
    });

    testWidgets('success shows only once the server confirms', (tester) async {
      progress.hold = Completer<void>();
      await start(tester);
      await write(tester, '  Adjourned to 12 Dec ');
      await pressTwice(tester, inSheet('Post Update'));

      expect(progress.posts, [('first', 'c1', 'Adjourned to 12 Dec')]);
      expect(find.text('Update saved.'), findsNothing);
      expect(cases.loads, 1);
      await tester.binding.handlePopRoute();
      await transition(tester);
      expect(find.byType(BottomSheet), findsOneWidget);

      progress.hold!.complete();
      await transition(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Update saved.'), findsOneWidget);
      expect(cases.loads, 2);

      // The next update starts empty.
      await press(tester, find.text('Quick case update'));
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
      await press(tester, inSheet('Post Update'));
      expect(typed(tester), 'Adjourned');
      expect(progress.posts, hasLength(1));

      progress.problem = null;
      await press(tester, inSheet('Post Update'));
      expect(find.text('Update saved.'), findsOneWidget);
    });

    testWidgets('an unconfirmed update has to be checked before another try', (
      tester,
    ) async {
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await post(tester, 'Adjourned');

      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      expect(enabled(tester, inSheet('Post Update')), isFalse);
      // The check looks for this text, so it cannot be edited meanwhile.
      expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);

      await press(tester, inSheet('Check case'));
      expect(find.textContaining('Still could not confirm.'), findsOneWidget);
      expect(enabled(tester, inSheet('Post Update')), isFalse);

      progress.posted = false;
      await press(tester, inSheet('Check case'));
      expect(
        find.text(
          'Not done. The update was not saved, so you can post it again.',
        ),
        findsOneWidget,
      );
      expect(typed(tester), 'Adjourned');
      expect(enabled(tester, inSheet('Post Update')), isTrue);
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
      await press(tester, inSheet('Check case'));

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Update saved.'), findsOneWidget);
      expect(progress.posts, hasLength(1));
    });

    testWidgets('leaving does not skip the check', (tester) async {
      progress.problem = CaseActionProblem.unconfirmed;
      await start(tester);
      await post(tester, 'Adjourned');
      await tester.binding.handlePopRoute();
      await transition(tester);
      expect(find.byType(BottomSheet), findsNothing);

      final comeBack = await leaveScreen(tester);
      await comeBack();

      await press(tester, find.text('Quick case update'));
      expect(typed(tester), 'Adjourned');
      expect(find.textContaining('Could not confirm.'), findsOneWidget);
      expect(enabled(tester, inSheet('Post Update')), isFalse);

      progress.posted = true;
      await press(tester, inSheet('Check case'));
      expect(find.text('Update saved.'), findsOneWidget);
      expect(progress.posts, hasLength(1));

      // Settled: the next update starts empty.
      await press(tester, find.text('Quick case update'));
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

        await press(tester, find.text('Quick case update'));
        expect(typed(tester), kept);
        expect(progress.posts, hasLength(1));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a case closed elsewhere takes no update', (tester) async {
      progress.problem = CaseActionProblem.outdated;
      await start(tester);
      await post(tester, 'Adjourned');

      expect(
        find.text(
          'Not done. This case is closed now, so no update can be added.',
        ),
        findsOneWidget,
      );
      expect(typed(tester), 'Adjourned');
      expect(inSheet('Post Update'), findsNothing);
      expect(cases.loads, 2);

      await pressTwice(tester, inSheet('Back to cases'));
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(EntryPage), findsOneWidget);
    });

    testWidgets('the button stays above the keyboard', (tester) async {
      await start(tester);
      tester.view.physicalSize = const Size(720, 1650);
      tester.view.devicePixelRatio = 2;
      tester.view.viewInsets = const FakeViewPadding(bottom: 560);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      await tester.ensureVisible(find.text('Quick case update'));
      await write(tester, 'Adjourned');

      expect(
        tester.getRect(inSheet('Post Update')).bottom,
        lessThanOrEqualTo((1650 - 560) / 2),
      );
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

    test('is kept while a weak connection interrupts the session', () async {
      auth.events.addError(Exception('Synthetic network failure'));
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

    await press(tester, find.text('اگلے مرحلے میں لے جائیں: سماعت'));
    await press(tester, inDialog('منتقل کریں'));
    expect(find.textContaining('تصدیق نہیں ہو سکی۔'), findsOneWidget);
    await press(tester, inDialog('مقدمات پر واپس جائیں'));

    await press(tester, find.text('فوری مقدمہ اپڈیٹ'));
    expect(inSheet('اپڈیٹ شامل کریں'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
