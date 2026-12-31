import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_controls.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/admin/data/supabase_suspended_lawyers_repository.dart';
import 'package:haqsathi/features/admin/domain/suspended_lawyer.dart';
import 'package:haqsathi/features/admin/presentation/suspended_lawyers.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class _Lawyers implements SuspendedLawyersRepository {
  List<SuspendedLawyer>? items = const [
    SuspendedLawyer(
      id: 'l1',
      name: 'Synthetic Khan',
      license: '2018-1123',
      reason: 'Synthetic reason',
    ),
  ];
  ReinstateProblem? problem;
  final sent = <(String id, String reason, bool listed)>[];

  @override
  Future<List<SuspendedLawyer>> suspended(String adminId) async =>
      items ?? (throw StateError('no connection'));

  @override
  Future<void> reinstate(
    String adminId,
    String lawyerId, {
    required String reason,
    required bool listed,
  }) async {
    sent.add((lawyerId, reason, listed));
    if (problem case final problem?) throw ReinstateFailure(problem);
    items = const [];
  }
}

void main() {
  group('the list', () {
    late FakeCitizenSession auth;
    late _Lawyers lawyers;
    setUp(() {
      auth = FakeCitizenSession();
      lawyers = _Lawyers();
    });
    tearDown(() => auth.events.close());

    Future<void> start(WidgetTester tester) => pumpFeature(
      tester,
      screen: const Scaffold(
        body: SingleChildScrollView(child: SuspendedLawyers()),
      ),
      overrides: [
        ...signedInOverrides(auth),
        suspendedLawyersRepositoryProvider.overrideWithValue(lawyers),
      ],
    );

    Finder inDialog(Finder target) =>
        find.descendant(of: find.byType(AlertDialog), matching: target);
    FilledButton confirm(WidgetTester tester) =>
        tester.widget(inDialog(find.widgetWithText(FilledButton, 'Reinstate')));

    /// Opens the question, gives a reason and sends it.
    Future<void> reinstate(WidgetTester tester) async {
      await tapText(tester, 'Reinstate');
      await tester.enterText(find.byType(TextField), 'Synthetic: cleared');
      await tester.pump();
      await tester.tap(
        inDialog(find.widgetWithText(FilledButton, 'Reinstate')),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the name, the licence and the reason', (tester) async {
      await start(tester);

      expect(find.text('Synthetic Khan'), findsOneWidget);
      expect(find.textContaining('2018-1123'), findsOneWidget);
      expect(
        find.text('Reason for the suspension: Synthetic reason'),
        findsOneWidget,
      );
    });

    testWidgets('a reason is needed, and the lawyer is not listed unless '
        'that is switched on', (tester) async {
      await start(tester);
      await tapText(tester, 'Reinstate');

      expect(
        find.text('Reinstate ${isolated('Synthetic Khan')}?'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Cancelled requests do not come back'),
        findsOneWidget,
      );
      expect(tester.widget<HaqSwitch>(find.byType(HaqSwitch)).value, isFalse);
      expect(confirm(tester).onPressed, isNull);
      await tapText(tester, 'Cancel');

      await reinstate(tester);
      expect(lawyers.sent, [('l1', 'Synthetic: cleared', false)]);
      expect(find.text('Lawyer reinstated.'), findsOneWidget);
      expect(find.text('No lawyer is suspended.'), findsOneWidget);
    });

    testWidgets('one without the consent can come back, but not be listed', (
      tester,
    ) async {
      lawyers.problem = ReinstateProblem.cannotBeListed;
      await start(tester);
      await tapText(tester, 'Reinstate');
      await tester.enterText(find.byType(TextField), 'Synthetic: cleared');
      await tapText(tester, 'Show in Find a lawyer again');
      await tester.tap(
        inDialog(find.widgetWithText(FilledButton, 'Reinstate')),
      );
      await tester.pumpAndSettle();
      expect(lawyers.sent.single.$3, isTrue);
      expect(find.textContaining('reinstated but not listed'), findsOneWidget);

      // The switch is off again, so the next try can work.
      lawyers.problem = null;
      await tester.tap(
        inDialog(find.widgetWithText(FilledButton, 'Reinstate')),
      );
      await tester.pumpAndSettle();
      expect(lawyers.sent.last.$3, isFalse);
      expect(find.text('Lawyer reinstated.'), findsOneWidget);
    });

    testWidgets('a try without an answer is checked before the next', (
      tester,
    ) async {
      lawyers.problem = ReinstateProblem.unconfirmed;
      await start(tester);
      await reinstate(tester);
      expect(find.text('Lawyer reinstated.'), findsNothing);
      expect(confirm(tester).onPressed, isNull);

      await tapText(tester, 'Check again');
      await tester.pumpAndSettle();
      expect(
        find.text('Not done. The lawyer is still suspended. Try again.'),
        findsOneWidget,
      );
      expect(confirm(tester).onPressed, isNotNull);

      await tester.tap(
        inDialog(find.widgetWithText(FilledButton, 'Reinstate')),
      );
      await tester.pumpAndSettle();
      lawyers.items = const [];
      await tapText(tester, 'Check again');
      await tester.pumpAndSettle();
      expect(find.text('Lawyer reinstated.'), findsOneWidget);
    });

    testWidgets('a list that does not load can be tried again', (tester) async {
      final saved = lawyers.items;
      lawyers.items = null;
      await start(tester);
      expect(
        find.text('Suspended lawyers could not be loaded.'),
        findsOneWidget,
      );
      expect(find.text('No lawyer is suspended.'), findsNothing);

      lawyers.items = saved;
      await tapText(tester, 'Try again');
      expect(find.text('Synthetic Khan'), findsOneWidget);
    });
  });
}
