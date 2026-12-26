import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/admin/data/supabase_suspended_lawyers_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_verified_lawyers_repository.dart';
import 'package:haqsathi/features/admin/domain/suspended_lawyer.dart';
import 'package:haqsathi/features/admin/domain/verified_lawyer.dart';
import 'package:haqsathi/features/admin/presentation/verified_lawyers.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

const _khan = VerifiedLawyer(
  id: 'l1',
  name: 'Synthetic Khan',
  license: '2018-1123',
  city: 'Lahore',
);
const _bibi = VerifiedLawyer(id: 'l2', license: '2020-0007');

class _Lawyers implements VerifiedLawyersRepository {
  List<VerifiedLawyer>? items = const [_khan, _bibi];
  SuspendProblem? problem;
  final sent = <(String id, String reason)>[];

  @override
  Future<List<VerifiedLawyer>> verified(String adminId) async =>
      items ?? (throw StateError('no connection'));

  @override
  Future<void> suspend(
    String adminId,
    String lawyerId, {
    required String reason,
  }) async {
    sent.add((lawyerId, reason));
    if (problem case final problem?) throw SuspendFailure(problem);
    items = const [_bibi];
  }
}

class _Suspended implements SuspendedLawyersRepository {
  List<SuspendedLawyer>? items = const [];

  @override
  Future<List<SuspendedLawyer>> suspended(String adminId) async =>
      items ?? (throw StateError('no connection'));

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  late FakeCitizenSession auth;
  late _Lawyers lawyers;
  late _Suspended suspended;
  setUp(() {
    auth = FakeCitizenSession();
    lawyers = _Lawyers();
    suspended = _Suspended();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester) => pumpFeature(
    tester,
    screen: const Scaffold(
      body: SingleChildScrollView(child: VerifiedLawyers()),
    ),
    overrides: [
      ...signedInOverrides(auth),
      verifiedLawyersRepositoryProvider.overrideWithValue(lawyers),
      suspendedLawyersRepositoryProvider.overrideWithValue(suspended),
    ],
  );

  Finder inDialog(Finder target) =>
      find.descendant(of: find.byType(AlertDialog).last, matching: target);

  Future<void> press(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  /// Opens the first lawyer's dialog, gives a reason and asks to suspend.
  Future<void> ask(WidgetTester tester) async {
    await press(tester, find.widgetWithText(OutlinedButton, 'Suspend').first);
    await tester.enterText(
      inDialog(find.byType(TextField)),
      'Synthetic: complaint',
    );
    await tester.pump();
    await press(
      tester,
      inDialog(find.widgetWithText(FilledButton, 'Suspend Lawyer')),
    );
  }

  /// Answers the confirmation.
  Future<void> confirm(WidgetTester tester) => press(
    tester,
    inDialog(find.widgetWithText(FilledButton, 'Suspend Lawyer')),
  );

  testWidgets('shows the name, the licence and the city', (tester) async {
    await start(tester);

    expect(find.text('Synthetic Khan'), findsOneWidget);
    expect(find.textContaining('2018-1123'), findsOneWidget);
    expect(find.textContaining('Lahore'), findsOneWidget);
    expect(find.textContaining('2020-0007'), findsOneWidget);
  });

  testWidgets('searches the name, the licence and the city', (tester) async {
    await start(tester);
    for (final query in ['khan', '1123', 'lahore']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pump();
      expect(find.text('Synthetic Khan'), findsOneWidget, reason: query);
      expect(find.textContaining('2020-0007'), findsNothing, reason: query);
    }
    await tester.enterText(find.byType(TextField), 'nobody');
    await tester.pump();
    expect(find.text('No verified lawyer matches.'), findsOneWidget);
  });

  testWidgets('says when there is none, and when the list did not load', (
    tester,
  ) async {
    lawyers.items = null;
    await start(tester);
    expect(find.text('Verified lawyers could not be loaded.'), findsOneWidget);

    lawyers.items = const [];
    await tapText(tester, 'Try again');
    expect(find.text('No lawyer is verified yet.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('needs a reason, then asks as Reports does', (tester) async {
    await start(tester);
    await press(tester, find.widgetWithText(OutlinedButton, 'Suspend').first);
    final button = tester.widget<FilledButton>(
      inDialog(find.widgetWithText(FilledButton, 'Suspend Lawyer')),
    );
    expect(button.onPressed, isNull);
    await press(tester, inDialog(find.text('Cancel')));

    await ask(tester);
    expect(find.text('Suspend ${isolated('Synthetic Khan')}?'), findsOneWidget);
    expect(find.textContaining('removed from Find a lawyer'), findsOneWidget);
    expect(find.textContaining('Phone sharing with them'), findsOneWidget);
    expect(find.textContaining('This report is closed'), findsNothing);

    await press(tester, inDialog(find.text('Cancel')));
    expect(lawyers.sent, isEmpty);
  });

  testWidgets('sends the reason once it is confirmed', (tester) async {
    await start(tester);
    await ask(tester);
    await confirm(tester);

    expect(lawyers.sent, [('l1', 'Synthetic: complaint')]);
    expect(find.text('Lawyer suspended.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Synthetic Khan'), findsNothing);
  });

  testWidgets('a refusal says nothing changed', (tester) async {
    lawyers.problem = SuspendProblem.notDone;
    await start(tester);
    await ask(tester);
    await confirm(tester);

    expect(find.textContaining('Not done.'), findsOneWidget);
    expect(find.text('Lawyer suspended.'), findsNothing);
  });

  testWidgets('no answer blocks another try until it is checked', (
    tester,
  ) async {
    lawyers.problem = SuspendProblem.unconfirmed;
    await start(tester);
    await ask(tester);
    await confirm(tester);

    FilledButton button() =>
        tester.widget(find.widgetWithText(FilledButton, 'Suspend Lawyer'));
    expect(find.textContaining('Could not confirm.'), findsOneWidget);
    expect(button().onPressed, isNull);

    suspended.items = null;
    await press(tester, find.text('Check again'));
    expect(find.textContaining('Still could not confirm'), findsOneWidget);
    expect(button().onPressed, isNull);

    suspended.items = const [];
    await press(tester, find.text('Check again'));
    expect(find.textContaining('Not done.'), findsOneWidget);
    expect(button().onPressed, isNotNull);

    await confirmAfterRetry(tester);
    suspended.items = const [
      SuspendedLawyer(id: 'l1', license: '2018-1123', reason: 'Synthetic'),
    ];
    await press(tester, find.text('Check again'));
    expect(find.text('Lawyer suspended.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });
}

/// A second try from the open dialog, confirmed, that gets no answer either.
Future<void> confirmAfterRetry(WidgetTester tester) async {
  for (var i = 0; i < 2; i++) {
    await tester.tap(find.widgetWithText(FilledButton, 'Suspend Lawyer').last);
    await tester.pumpAndSettle();
  }
}
