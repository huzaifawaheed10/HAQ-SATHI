import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/core/theme/haq_key.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/cases/data/lawyer_case_repository.dart';
import 'package:haqsathi/features/cases/data/phone_hearing_reminders.dart';
import 'package:haqsathi/features/cases/data/case_progress_repository.dart';
import 'package:haqsathi/features/cases/data/voice_note_repository.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/cases/domain/voice_note.dart';
import 'package:haqsathi/features/contacts/domain/contact_state.dart';
import 'package:haqsathi/core/platform/voice.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/features/cases/domain/lawyer_case_draft.dart';
import 'package:haqsathi/features/cases/presentation/new_case_screen.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../support/fake_hearing_reminders.dart';
import '../../support/fake_voice.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

/// Saves in memory; never reaches Supabase.
class FakeCases implements LawyerCaseRepository {
  Completer<void>? hold;

  /// Thrown by the next saves, one each; later saves succeed.
  final failures = <Object>[];

  /// The case that a check finds, or null for none.
  String? savedAnswer;

  /// What the check throws instead.
  Object? checkError;
  final created = <NewCaseDraft>[];
  final checked = <NewCaseDraft>[];

  @override
  Future<String> create(String lawyerId, NewCaseDraft draft) async {
    if (failures.isNotEmpty) throw failures.removeAt(0);
    created.add(draft);
    await hold?.future;
    return 'k1';
  }

  @override
  Future<String?> findSaved(String lawyerId, NewCaseDraft draft) async {
    checked.add(draft);
    if (checkError case final error?) throw error;
    return savedAnswer;
  }
}

/// The case list: the cases [saved] holds, as get_my_cases would return
/// them. It counts its loads, so a test can tell a return to the same Cases
/// screen from a new one.
class _CaseList implements LawyerWorkRepository {
  _CaseList(this.saved);
  final FakeCases saved;
  int loads = 0;

  @override
  SupabaseClient get client => throw UnimplementedError('Not used in tests');

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    if (!cases) return const [];
    loads++;
    return [
      for (final (index, draft) in saved.created.indexed)
        LawyerWorkItem(
          id: 'case-$index',
          title: draft.title,
          status: 'filed',
          clientName: draft.clientName,
          court: draft.court,
          hearingAt: draft.hearingAt,
        ),
    ];
  }
}

class _Requests implements LawyerWorkRepository {
  _Requests(this.items);
  final List<LawyerWorkItem> items;

  @override
  Future<List<LawyerWorkItem>> load(
    String owner, {
    required bool cases,
  }) async => cases ? const [] : items;

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Payments implements CaseProgressRepository {
  bool fails = false;
  final paid = <String>[];

  @override
  Future<void> markPaid(String lawyerId, String caseId) async {
    paid.add(caseId);
    if (fails) throw const CaseActionFailure(CaseActionProblem.unconfirmed);
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

const _notSaved = 'The case was not saved. Your entries are kept. Try again.';
const _unconfirmed =
    'The app could not confirm that the case was saved. Your entries are '
    'kept. Check your connection and save again; the case will not be saved '
    'twice.';

/// Whether any text field has focus, which is what keeps the keyboard up.
bool _textFieldFocused() => find
    .byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus)
    .evaluate()
    .isNotEmpty;

const _verifiedLawyer = AccountStatus(
  role: AccountRole.lawyer,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.verified,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

void main() {
  late FakeCitizenSession auth;
  late FakeCases repo;
  late FakeHearingReminders phone;
  late FakeVoice voice;
  late FakeVoiceNotes notes;
  late _Payments payments;

  setUp(() {
    voice = FakeVoice();
    notes = FakeVoiceNotes();
    payments = _Payments();
    auth = FakeCitizenSession();
    repo = FakeCases();
    phone = FakeHearingReminders();
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    String? requestId,
    List<LawyerWorkItem> requests = const [],
  }) => pumpFeature(
    tester,
    screen: NewCaseScreen(requestId: requestId),
    overrides: [
      if (requests.isNotEmpty)
        lawyerWorkRepositoryProvider.overrideWithValue(_Requests(requests)),
      phoneVoiceProvider.overrideWithValue(voice),
      voiceNoteRepositoryProvider.overrideWithValue(notes),
      caseProgressRepositoryProvider.overrideWithValue(payments),
      ...signedInOverrides(auth),
      lawyerCaseRepositoryProvider.overrideWithValue(repo),
      hearingRemindersProvider.overrideWithValue(phone),
    ],
  );

  /// The text field whose label is [label].
  Finder field(String label) => find.descendant(
    of: find.widgetWithText(LabeledField, label),
    matching: find.byType(TextField),
  );

  /// Chooses who follows the case.
  Future<void> notify(WidgetTester tester, String who) async {
    await tapText(tester, 'Nobody');
    await tester.pumpAndSettle();
    await tester.tap(find.text(who).last);
    await tester.pumpAndSettle();
  }

  /// Taps Save and gives the async write real frame time to finish.
  Future<void> save(WidgetTester tester) async {
    await tapText(tester, 'Save Case');
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Picks the 15th of next month, so the hearing is never in the past.
  Future<void> pickNextMonthDate(WidgetTester tester) async {
    await tester.tap(find.text('Choose a date'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15').first, warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'OK'));
    await tester.pumpAndSettle();
  }

  /// Sets 10:00 AM through the time picker's text-input mode, because the
  /// dial numbers are painted and cannot be tapped by text. The picker starts
  /// at the current time, so AM is chosen explicitly; otherwise a run after
  /// midday keeps PM and saves 22:00. The date is next month, so 10:00 AM is
  /// always in the future.
  Future<void> pickTime(WidgetTester tester) async {
    await tester.tap(find.text('Choose a time'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find
          .descendant(
            of: find.byType(TimePickerDialog),
            matching: find.byType(TextField),
          )
          .at(0),
      '10',
    );
    await tester.enterText(
      find
          .descendant(
            of: find.byType(TimePickerDialog),
            matching: find.byType(TextField),
          )
          .at(1),
      '00',
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.text('AM'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK').last);
    await tester.pumpAndSettle();
  }

  Future<void> fillValid(WidgetTester tester, {String fee = '15000'}) async {
    await tester.enterText(field('Case title'), 'State vs Khan');
    await tester.enterText(field('Client name'), 'Hamza Tariq');
    await tester.enterText(field('Court / place'), 'Peshawar District Court');
    await settle(tester);
    await tapText(tester, 'Criminal');
    await pickNextMonthDate(tester);
    await pickTime(tester);
    await tester.enterText(field('Fee (Rs.)'), fee);
    await settle(tester);
  }

  testWidgets('the form shows the design fields and the Lawyer header', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('New Case'), findsWidgets);
    expect(find.text('Lawyer'), findsOneWidget);
    expect(find.text('Case title'), findsOneWidget);
    expect(find.text('Client name'), findsOneWidget);
    expect(find.text('Court / place'), findsOneWidget);
    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Remind me'), findsOneWidget);
    expect(find.text('Save Case'), findsOneWidget);
    expect(find.text('Stage'), findsNothing);
  });

  testWidgets('the chosen date stands as in the design, the day first', (
    tester,
  ) async {
    await start(tester);
    await pickNextMonthDate(tester);

    final today = DateTime.now();
    final chosen = DateTime(today.year, today.month + 1, 15);
    // On its button and at the top of the page.
    expect(
      find.text(DateFormat('d MMM yyyy').format(chosen)),
      findsNWidgets(2),
    );
  });

  for (final (width, types) in [(320.0, false), (360.0, true)]) {
    testWidgets('all of the clock can be seen on a phone of $width dp', (
      tester,
    ) async {
      await start(tester);
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpAndSettle();
      await tapText(tester, 'Choose a time');
      await tester.pumpAndSettle();

      void nothingIsBesideIt() {
        final lists = find.descendant(
          of: find.byType(TimePickerDialog),
          matching: find.byType(SingleChildScrollView),
        );
        expect(lists, findsNWidgets(2));
        for (final list in lists.evaluate()) {
          final position = Scrollable.of(
            tester.element(
              find
                  .descendant(
                    of: find.byWidget(list.widget),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            ),
            axis: (list.widget as SingleChildScrollView).scrollDirection,
          ).position;
          expect(position.maxScrollExtent, 0);
        }
      }

      nothingIsBesideIt();
      // To type the time, Material needs a wider window.
      final typing = find.byIcon(Icons.keyboard_outlined);
      expect(typing, types ? findsOneWidget : findsNothing);
      if (!types) return;
      await tester.tap(typing);
      await tester.pumpAndSettle();
      nothingIsBesideIt();
    });
  }

  testWidgets('the voice note begins with a round, thick button', (
    tester,
  ) async {
    await start(tester, requestId: 'r1');

    final record = find.byTooltip('Start recording');
    await tester.scrollUntilVisible(
      record,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final button = find.descendant(
      of: record,
      matching: find.byType(FilledButton),
    );
    final key = tester.widget<Material>(
      find.descendant(of: button, matching: find.byType(Material)),
    );
    final KeyShape(:look, :corner) = key.shape! as KeyShape;
    expect(look.depth, greaterThan(0));
    expect(corner, greaterThanOrEqualTo(tester.getSize(button).height / 2 - 1));
  });

  testWidgets('a case without a request cannot be shared', (tester) async {
    await start(tester);

    expect(find.text('Notify client'), findsNothing);
    expect(
      find.text('Only a case made from an accepted request can be shared.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Start recording'), findsNothing);
  });

  testWidgets('a case from a request is private unless sharing is chosen', (
    tester,
  ) async {
    await start(tester, requestId: 'r1');
    await fillValid(tester);
    await save(tester);

    expect(repo.created.single.requestId, 'r1');
    expect(repo.created.single.share, isFalse);
  });

  testWidgets('sharing asks once more, with the name and what is seen', (
    tester,
  ) async {
    await start(tester, requestId: 'r1');
    await fillValid(tester);
    await notify(tester, 'The client of this request');
    await save(tester);

    expect(
      find.text('Share this case with ${isolated('Hamza Tariq')}?'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Private notes and the fee stay with you.'),
      findsOneWidget,
    );
    expect(repo.created, isEmpty);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
    await tester.pumpAndSettle();
    expect(repo.created, isEmpty);

    await save(tester);
    await tester.tap(find.text('Save and share'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(repo.created.single.share, isTrue);
  });

  testWidgets('a new case can notify the citizen of any accepted request', (
    tester,
  ) async {
    auth.status = _verifiedLawyer;
    await start(
      tester,
      requests: const [
        LawyerWorkItem(id: 'r1', title: 'x', status: 'sent'),
        LawyerWorkItem(
          id: 'r2',
          title: 'x',
          status: 'accepted',
          citizenName: 'Synthetic Tariq',
        ),
        LawyerWorkItem(
          id: 'r3',
          title: 'x',
          status: 'accepted',
          contact: ContactState.gone,
          citizenName: 'Synthetic Gone',
        ),
      ],
    );
    await tapText(tester, 'Nobody');
    await tester.pumpAndSettle();
    expect(find.textContaining('Synthetic Gone'), findsNothing);
    await tester.tap(
      find.text('${isolated('Synthetic Tariq')} (accepted request)').last,
    );
    await tester.pumpAndSettle();
    // The name of the client goes with it.
    expect(
      tester.widget<TextField>(field('Client name')).controller!.text,
      'Synthetic Tariq',
    );
    expect(
      find.textContaining('Only ${isolated('Synthetic Tariq')} will see'),
      findsOneWidget,
    );
    await fillValid(tester);
    await save(tester);
    await tester.tap(find.text('Save and share'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      (repo.created.single.requestId, repo.created.single.share),
      ('r2', true),
    );
  });

  group('voice note', () {
    Future<void> record(WidgetTester tester) async {
      for (final button in ['Start recording', 'Stop recording']) {
        await tester.ensureVisible(find.byTooltip(button));
        await tester.tap(find.byTooltip(button));
        await settle(tester);
      }
    }

    testWidgets('goes on the case once it is saved', (tester) async {
      await start(tester, requestId: 'r1');
      await fillValid(tester);
      await record(tester);
      await notify(tester, 'The client of this request');
      await save(tester);
      expect(notes.saved, isEmpty);
      await tester.tap(find.text('Save and share'));
      await tester.pump(const Duration(milliseconds: 500));
      await settle(tester);
      expect(notes.saved.single.$1, 'k1');
      expect(find.text('STUB /lawyer/cases'), findsOneWidget);
    });

    testWidgets('needs somebody who hears it', (tester) async {
      await start(tester, requestId: 'r1');
      await fillValid(tester);
      await record(tester);
      await save(tester);
      expect(
        find.text('Choose who hears the voice note, or remove it.'),
        findsOneWidget,
      );
      expect(repo.created, isEmpty);
      await tapText(tester, 'Remove');
      await save(tester);
      expect(repo.created, hasLength(1));
    });

    testWidgets('that is not saved does not hide that the case is', (
      tester,
    ) async {
      notes.problem = VoiceNoteProblem.notDone;
      await start(tester, requestId: 'r1');
      await fillValid(tester);
      await record(tester);
      await notify(tester, 'The client of this request');
      await save(tester);
      await tester.tap(find.text('Save and share'));
      await tester.pump(const Duration(milliseconds: 500));
      await settle(tester);
      expect(find.text('STUB /lawyer/cases'), findsOneWidget);
      expect(
        find.textContaining('The case is saved, but the voice note is not.'),
        findsOneWidget,
      );
    });
  });

  for (final fails in [false, true]) {
    testWidgets('a paid case is created and then marked as paid '
        '(${fails ? 'without' : 'with'} an answer)', (tester) async {
      payments.fails = fails;
      await start(tester);
      await fillValid(tester);
      await tapText(tester, 'Paid');
      await save(tester);
      expect(repo.created.single.payment.atFirst, CasePayment.unpaid);
      expect(repo.created.single.feePaisa, 1500000);
      expect(payments.paid, ['k1']);
      expect(find.text('STUB /lawyer/cases'), findsOneWidget);
      expect(
        find.textContaining('but not that the fee is paid'),
        fails ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('the phone is asked about notifications for a reminder only', (
    tester,
  ) async {
    await start(tester);
    await fillValid(tester);
    await save(tester);
    expect(repo.created, hasLength(1));
    expect(phone.asked, 0);
  });

  testWidgets('without the permission the case is saved all the same', (
    tester,
  ) async {
    phone.isAllowed = false;
    await start(tester);
    await fillValid(tester);
    await tapText(tester, 'None');
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 day before').last);
    await tester.pumpAndSettle();
    await save(tester);
    expect(phone.asked, 1);
    expect(repo.created.single.reminderMinutes, caseReminderOneDayBefore);
  });

  testWidgets('saving an empty form says what to fix', (tester) async {
    await start(tester);

    await save(tester);

    expect(find.text('Enter the case title.'), findsOneWidget);
    expect(find.text('Enter the client name.'), findsOneWidget);
    expect(find.text('Enter the court or place.'), findsOneWidget);
    expect(find.text('Choose a case type.'), findsOneWidget);
    expect(find.text('Choose the next hearing date.'), findsOneWidget);
    expect(find.text('Choose the hearing time.'), findsOneWidget);
    expect(find.text('Enter the fee.'), findsOneWidget);
    expect(repo.created, isEmpty);
  });

  testWidgets('an unpaid case needs a fee above zero', (tester) async {
    await start(tester);
    await fillValid(tester, fee: '0');

    await save(tester);

    expect(
      find.text('Enter a fee above zero, or choose Free.'),
      findsOneWidget,
    );
    expect(repo.created, isEmpty);
  });

  testWidgets('a free case hides the fee and saves zero', (tester) async {
    await start(tester);
    await fillValid(tester);
    await tapText(tester, 'Free');
    await settle(tester);

    expect(find.text('Fee (Rs.)'), findsNothing);
    await save(tester);

    expect(repo.created.single.payment, CasePayment.free);
    expect(repo.created.single.feePaisa, 0);
  });

  testWidgets('saving shows progress while the write is in flight', (
    tester,
  ) async {
    repo.hold = Completer<void>();
    await start(tester);
    await fillValid(tester);

    await save(tester);

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    final draft = repo.created.single;
    expect(draft.clientName, 'Hamza Tariq');
    expect(draft.title, 'State vs Khan');
    expect(draft.court, 'Peshawar District Court');
    expect(draft.feePaisa, 1500000);
    expect(draft.payment, CasePayment.unpaid);
    expect(draft.reminderMinutes, isNull);
    expect(draft.hearingAt.hour, 10);
  });

  testWidgets('the one-day reminder preset is saved as 1440 minutes', (
    tester,
  ) async {
    await start(tester);
    await fillValid(tester);
    await tapText(tester, 'None');
    await settle(tester);
    await tapText(tester, '1 day before');
    await settle(tester);

    await save(tester);

    expect(repo.created.single.reminderMinutes, 1440);
  });

  testWidgets('a successful save returns to the cases list', (tester) async {
    await start(tester);
    await fillValid(tester);

    await save(tester);

    expect(repo.created.single.caseType, CaseType.criminal);
    expect(find.text('STUB /lawyer/cases'), findsOneWidget);
  });

  testWidgets('a refused save says it was not saved and keeps the entries', (
    tester,
  ) async {
    repo.failures.add(const CaseSaveFailure(CaseSaveProblem.notSaved));
    await start(tester);
    await fillValid(tester);

    await save(tester);

    expect(find.text(_notSaved), findsOneWidget);
    expect(find.text('STUB /lawyer/cases'), findsNothing);
    expect(find.text('State vs Khan'), findsOneWidget);
    expect(find.text('Hamza Tariq'), findsOneWidget);
    expect(find.text('Peshawar District Court'), findsOneWidget);
    expect(find.text('15000'), findsOneWidget);
    // The Save button works again.
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save Case'),
    );
    expect(button.onPressed, isNotNull);

    // Nothing was sent, so saving again does not look for the case first.
    await save(tester);
    expect(repo.checked, isEmpty);
    expect(repo.created, hasLength(1));
    expect(find.text('STUB /lawyer/cases'), findsOneWidget);
  });

  testWidgets('a save with no answer says so and keeps the entries', (
    tester,
  ) async {
    repo.failures.add(const CaseSaveFailure(CaseSaveProblem.unconfirmed));
    await start(tester);
    await fillValid(tester);

    await save(tester);

    expect(find.text(_unconfirmed), findsOneWidget);
    expect(find.text('STUB /lawyer/cases'), findsNothing);
    expect(find.text('State vs Khan'), findsOneWidget);
    expect(find.text('Hamza Tariq'), findsOneWidget);
  });

  testWidgets('an unexpected error is treated as a save with no answer', (
    tester,
  ) async {
    repo.failures.add(StateError('network'));
    await start(tester);
    await fillValid(tester);

    await save(tester);

    expect(find.text(_unconfirmed), findsOneWidget);
    expect(find.text('Hamza Tariq'), findsOneWidget);
  });

  testWidgets('after a save with no answer, a case found saved is not saved '
      'twice', (tester) async {
    repo.failures.add(const CaseSaveFailure(CaseSaveProblem.unconfirmed));
    await start(tester);
    await fillValid(tester);
    await save(tester);
    expect(find.text(_unconfirmed), findsOneWidget);

    repo.savedAnswer = 'k7';
    await save(tester);

    expect(repo.checked.single.title, 'State vs Khan');
    expect(repo.created, isEmpty);
    expect(find.text('STUB /lawyer/cases'), findsOneWidget);
  });

  testWidgets('after a save with no answer, a case not found is saved', (
    tester,
  ) async {
    repo.failures.add(const CaseSaveFailure(CaseSaveProblem.unconfirmed));
    await start(tester);
    await fillValid(tester);
    await save(tester);

    await save(tester);

    expect(repo.checked, hasLength(1));
    expect(repo.created.single.title, 'State vs Khan');
    expect(find.text('STUB /lawyer/cases'), findsOneWidget);
  });

  testWidgets('if the check itself gets no answer, nothing is saved', (
    tester,
  ) async {
    repo.failures.add(const CaseSaveFailure(CaseSaveProblem.unconfirmed));
    repo.checkError = const CaseSaveFailure(CaseSaveProblem.unconfirmed);
    await start(tester);
    await fillValid(tester);
    await save(tester);

    await save(tester);

    expect(repo.checked, hasLength(1));
    expect(repo.created, isEmpty);
    expect(find.text(_unconfirmed), findsOneWidget);
    expect(find.text('Hamza Tariq'), findsOneWidget);
  });

  testWidgets('the keyboard does not come back after the date and time '
      'pickers', (tester) async {
    await start(tester);
    await tester.tap(field('Court / place'));
    await tester.pump();
    expect(_textFieldFocused(), isTrue);
    expect(tester.testTextInput.isVisible, isTrue);

    await pickNextMonthDate(tester);

    expect(_textFieldFocused(), isFalse, reason: 'after the date picker');
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(field('Court / place'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await pickTime(tester);

    expect(_textFieldFocused(), isFalse, reason: 'after the time picker');
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('the keyboard does not come back after the reminder menu', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(field('Court / place'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tapText(tester, 'None');
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 day before').last);
    await tester.pumpAndSettle();

    expect(_textFieldFocused(), isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  group('opened from Cases', () {
    late _CaseList list;
    late ProviderContainer container;
    late List<String> platformCalls;

    String location() => container
        .read(appRouterProvider)
        .routerDelegate
        .currentConfiguration
        .last
        .matchedLocation;

    /// The whole app, signed in as a verified lawyer, with New Case opened
    /// from the button on Cases.
    Future<void> openNewCase(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // SystemNavigator.pop on this channel is what closes the app.
      platformCalls = [];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        platformCalls.add(call.method);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      auth.status = _verifiedLawyer;
      list = _CaseList(repo);
      container = ProviderContainer.test(
        overrides: [
          ...signedInOverrides(auth),
          lawyerWorkRepositoryProvider.overrideWithValue(list),
          lawyerCaseRepositoryProvider.overrideWithValue(repo),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const HaqSathiApp(),
        ),
      );
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go(lawyerCasesPath);
      await tester.pumpAndSettle();
      // One load for the hearing line on Requests, where the app starts, and
      // one for Cases.
      expect(list.loads, 2);

      await tapText(tester, 'New Case');
      await tester.pumpAndSettle();

      expect(location(), lawyerNewCasePath);
      expect(find.byType(NewCaseScreen), findsOneWidget);
      // Cases stays underneath, so there is a page to go back to.
      expect(container.read(appRouterProvider).canPop(), isTrue);
    }

    /// The phone's Back button or gesture.
    Future<void> systemBack(WidgetTester tester) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/navigation',
        const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
        (_) {},
      );
      await tester.pumpAndSettle();
    }

    void expectSameCasesScreen() {
      // The app stayed open, on the Cases screen that opened New Case rather
      // than a new one.
      expect(platformCalls, isNot(contains('SystemNavigator.pop')));
      expect(location(), lawyerCasesPath);
      expect(find.byType(NewCaseScreen), findsNothing);
      expect(find.text('Discard this case?'), findsNothing);
      expect(list.loads, 2);
    }

    testWidgets('Back on an empty form returns to Cases', (tester) async {
      await openNewCase(tester);

      await systemBack(tester);

      expectSameCasesScreen();
    });

    testWidgets('with an entry, Back asks first and Keep editing stays', (
      tester,
    ) async {
      await openNewCase(tester);
      await tester.enterText(field('Case title'), 'State vs Khan');

      await systemBack(tester);

      expect(find.text('Discard this case?'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();

      expect(find.text('Discard this case?'), findsNothing);
      expect(location(), lawyerNewCasePath);
      expect(find.text('State vs Khan'), findsOneWidget);
      expect(platformCalls, isNot(contains('SystemNavigator.pop')));
    });

    testWidgets('with an entry, Discard returns to Cases', (tester) async {
      await openNewCase(tester);
      await tester.enterText(field('Case title'), 'State vs Khan');

      await systemBack(tester);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expectSameCasesScreen();
    });

    testWidgets('Back asks the same question once something is chosen', (
      tester,
    ) async {
      await openNewCase(tester);
      await tapText(tester, 'Criminal');

      await systemBack(tester);

      expect(find.text('Discard this case?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expectSameCasesScreen();
    });

    testWidgets('a saved case returns to Cases with the new case listed', (
      tester,
    ) async {
      await openNewCase(tester);
      expect(find.text('No cases yet.'), findsNothing);
      await fillValid(tester);

      await save(tester);
      await tester.pumpAndSettle();

      expect(repo.created, hasLength(1));
      expect(location(), lawyerCasesPath);
      expect(find.text('Discard this case?'), findsNothing);
      expect(list.loads, 3);
      expect(platformCalls, isNot(contains('SystemNavigator.pop')));
      // The reloaded list shows the new case's card and its hearing, which is
      // also the next one, at the top of the page.
      expect(find.text(isolated('State vs Khan')), findsNWidgets(3));
      expect(
        find.text(
          'Client: ${isolated('Hamza Tariq')}\u00A0· '
          '${isolated('Peshawar District Court')}',
        ),
        findsOneWidget,
      );
      expect(find.text('Stage: Filed (1\u00A0of\u00A06)'), findsOneWidget);
      expect(find.text('No cases yet.'), findsNothing);
    });

    testWidgets('a failed save stays on New Case with the entries', (
      tester,
    ) async {
      repo.failures.add(const CaseSaveFailure(CaseSaveProblem.notSaved));
      await openNewCase(tester);
      await fillValid(tester);

      await save(tester);
      await tester.pumpAndSettle();

      expect(location(), lawyerNewCasePath);
      expect(find.text(_notSaved), findsOneWidget);
      expect(find.text('Hamza Tariq'), findsOneWidget);
      expect(list.loads, 2);
    });

    testWidgets('on an empty form, a bottom tab leaves at once', (
      tester,
    ) async {
      await openNewCase(tester);

      await tester.tap(find.text('Requests'));
      await tester.pumpAndSettle();

      expect(find.text('Discard this case?'), findsNothing);
      expect(location(), lawyerRequestsPath);
      expect(find.byType(NewCaseScreen), findsNothing);
    });

    testWidgets('with an entry, a bottom tab asks and Keep editing stays', (
      tester,
    ) async {
      await openNewCase(tester);
      await tester.enterText(field('Case title'), 'State vs Khan');

      await tester.tap(find.text('Requests'));
      await tester.pumpAndSettle();

      expect(find.text('Discard this case?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();

      expect(find.text('Discard this case?'), findsNothing);
      expect(location(), lawyerNewCasePath);
      expect(find.text('State vs Khan'), findsOneWidget);
    });

    testWidgets('with an entry, a bottom tab asks and Discard opens the tab', (
      tester,
    ) async {
      await openNewCase(tester);
      await tapText(tester, 'Criminal');

      await tester.tap(find.text('Earnings'));
      await tester.pumpAndSettle();

      expect(find.text('Discard this case?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();

      expect(find.text('Discard this case?'), findsNothing);
      expect(location(), lawyerEarningsPath);
      expect(find.byType(NewCaseScreen), findsNothing);
      expect(repo.created, isEmpty);
    });
  });
}
