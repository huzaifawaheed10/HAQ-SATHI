import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/cases/data/lawyer_case_repository.dart';
import 'package:haqsathi/features/cases/domain/lawyer_case_draft.dart';
import 'package:haqsathi/features/cases/presentation/new_case_screen.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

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

/// An empty case list that counts its loads, so a test can tell a return to
/// the same Cases screen from a new one.
class _CaseList implements LawyerWorkRepository {
  int loads = 0;

  @override
  SupabaseClient get client => throw UnimplementedError('Not used in tests');

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    if (cases) loads++;
    return const [];
  }
}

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
      list = _CaseList();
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
      expect(list.loads, 1);

      await tapText(tester, '+ New Case');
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
      expect(list.loads, 1);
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

    testWidgets('Cancel asks the same question once something is chosen', (
      tester,
    ) async {
      await openNewCase(tester);
      await tapText(tester, 'Criminal');

      await tapText(tester, 'Cancel');
      await tester.pumpAndSettle();

      expect(find.text('Discard this case?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expectSameCasesScreen();
    });

    testWidgets('a saved case returns to Cases and reloads the list', (
      tester,
    ) async {
      await openNewCase(tester);
      await fillValid(tester);

      await save(tester);
      await tester.pumpAndSettle();

      expect(repo.created, hasLength(1));
      expect(location(), lawyerCasesPath);
      expect(find.text('Discard this case?'), findsNothing);
      expect(list.loads, 2);
      expect(platformCalls, isNot(contains('SystemNavigator.pop')));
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
