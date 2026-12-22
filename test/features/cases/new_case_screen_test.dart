import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/cases/data/lawyer_case_repository.dart';
import 'package:haqsathi/features/cases/domain/lawyer_case_draft.dart';
import 'package:haqsathi/features/cases/presentation/new_case_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class FakeCases implements LawyerCaseRepository {
  Completer<void>? hold;
  Object? error;
  final created = <NewCaseDraft>[];

  @override
  Future<void> create(String lawyerId, NewCaseDraft draft) async {
    if (error case final failure?) throw failure;
    created.add(draft);
    await hold?.future;
  }
}

void main() {
  late FakeCitizenSession auth;
  late FakeCases repo;

  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeCases();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester, {bool connected = true}) =>
      pumpFeature(
        tester,
        screen: const NewCaseScreen(),
        overrides: [
          ...signedInOverrides(auth),
          lawyerCaseRepositoryProvider.overrideWithValue(
            connected ? repo : const NotConnectedLawyerCaseRepository(),
          ),
        ],
      );

  /// The text field whose label is [label].
  Finder field(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(TextField));

  /// Taps Save and gives the async write real frame time to finish.
  Future<void> save(WidgetTester tester) async {
    await tapText(tester, 'Save Case');
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Picks the 15th of next month, so the hearing is never in the past.
  Future<void> pickNextMonthDate(WidgetTester tester) async {
    await tester.tap(find.text('Pick date'));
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
    await tester.tap(find.text('Pick time'));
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
    expect(find.text('Next hearing date'), findsOneWidget);
    expect(find.text('Hearing time'), findsOneWidget);
    expect(find.text('Remind me'), findsOneWidget);
    expect(find.text('Save Case'), findsOneWidget);
    expect(find.text('Stage'), findsNothing);
  });

  testWidgets('notify client and voice note are shown as not connected', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('Notify client'), findsOneWidget);
    expect(find.text('Voice note for the client'), findsOneWidget);
    expect(find.text('Not connected yet'), findsNWidgets(2));
    expect(find.textContaining('Only the notified client'), findsNothing);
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

    expect(find.text('An unpaid case needs a fee above zero.'), findsOneWidget);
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

  testWidgets('without a backend the form keeps entries and says why', (
    tester,
  ) async {
    await start(tester, connected: false);
    await fillValid(tester);

    await save(tester);

    expect(
      find.text(
        'Saving cases is not connected yet. Your entries are kept on this screen.',
      ),
      findsOneWidget,
    );
    expect(find.text('Hamza Tariq'), findsOneWidget);
  });

  testWidgets('a failed save reports that the case was not saved', (
    tester,
  ) async {
    repo.error = StateError('network');
    await start(tester);
    await fillValid(tester);

    await save(tester);

    expect(
      find.text('The case could not be saved. Try again.'),
      findsOneWidget,
    );
  });
}
