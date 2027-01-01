import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/cases/data/case_progress_repository.dart';
import 'package:haqsathi/features/cases/domain/case_fee.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/earnings/data/earnings_repository.dart';
import 'package:haqsathi/features/earnings/domain/earnings.dart';
import 'package:haqsathi/features/earnings/presentation/earnings_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class FakeEarnings implements EarningsRepository {
  Completer<EarningsSummary>? hold;
  Object? error;
  EarningsSummary summary_ = const EarningsSummary(entries: []);
  final periods = <EarningsPeriod>[];

  @override
  Future<EarningsSummary> summary(
    String lawyerId,
    EarningsPeriod period,
  ) async {
    periods.add(period);
    if (error case final failure?) throw failure;
    return hold == null ? summary_ : hold!.future;
  }
}

/// Only the payment is used on this screen; the case tests cover its answers.
class _Payments implements CaseProgressRepository {
  final paid = <(String lawyer, String id)>[];

  @override
  Future<void> markPaid(String lawyerId, String caseId) async =>
      paid.add((lawyerId, caseId));

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Not used in tests');
}

const _received = FeeEntry(
  caseId: 'c1',
  title: 'Synthetic paid case',
  clientName: 'Hamza Tariq',
  amountPaisa: 4500000,
  status: FeeStatus.paid,
);
const _owed = FeeEntry(
  caseId: 'c2',
  title: 'Synthetic unpaid case',
  clientName: 'Sara Khan',
  amountPaisa: 1200000,
  status: FeeStatus.unpaid,
);
const _free = FeeEntry(
  caseId: 'c3',
  title: 'Synthetic free case',
  clientName: 'Pro bono client',
  amountPaisa: 0,
  status: FeeStatus.free,
);

void main() {
  late FakeCitizenSession auth;
  late FakeEarnings repo;
  late _Payments payments;

  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeEarnings();
    payments = _Payments();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester) => pumpFeature(
    tester,
    screen: const EarningsScreen(),
    overrides: [
      ...signedInOverrides(auth),
      earningsRepositoryProvider.overrideWithValue(repo),
      caseProgressRepositoryProvider.overrideWithValue(payments),
    ],
  );

  testWidgets('loading shows progress', (tester) async {
    repo.hold = Completer<EarningsSummary>();
    await start(tester);

    expect(find.text('Loading earnings…'), findsOneWidget);
  });

  testWidgets('a real failure offers a retry', (tester) async {
    repo.error = StateError('network');
    await start(tester);

    expect(find.text('Earnings could not be loaded'), findsOneWidget);
    repo.error = null;
    await tapText(tester, 'Try again');

    expect(repo.periods.length, 2);
  });

  testWidgets('no fees shows the empty state', (tester) async {
    await start(tester);

    expect(find.text('No fees yet'), findsOneWidget);
  });

  testWidgets('success shows totals, pending and paid lists', (tester) async {
    repo.summary_ = const EarningsSummary(entries: [_received, _owed, _free]);
    await start(tester);

    expect(find.text('Money received'), findsOneWidget);
    expect(find.text('Rs.\u00A045,000'), findsWidgets);
    expect(find.text('Rs.\u00A012,000'), findsWidgets);
    // Completed means paid or free: one paid and one free of three cases.
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('Free cases taken so far'), findsOneWidget);
    // Completed includes the free case.
    expect(find.text('2 cases'), findsOneWidget);
    expect(find.text('1 case'), findsNWidgets(2));
    expect(find.text(isolated('Sara Khan')), findsNothing);

    await chooseFromMenu(tester, 'Payments');
    expect(find.text(isolated('Sara Khan')), findsOneWidget);
    expect(find.text(isolated('Hamza Tariq')), findsOneWidget);
  });

  testWidgets('shows the average fee and the cases by court', (tester) async {
    repo.summary_ = const EarningsSummary(
      entries: [
        FeeEntry(
          caseId: 'c1',
          title: 't',
          clientName: 'n',
          amountPaisa: 4500000,
          status: FeeStatus.paid,
          court: 'Synthetic High Court',
        ),
        FeeEntry(
          caseId: 'c2',
          title: 't2',
          clientName: 'n2',
          amountPaisa: 1500000,
          status: FeeStatus.unpaid,
          court: 'Synthetic High Court',
        ),
        _free,
      ],
    );
    await start(tester);

    await chooseFromMenu(tester, 'Average fee and courts');
    expect(find.text('Average fee, without free cases'), findsOneWidget);
    expect(find.text('Rs.\u00A030,000'), findsOneWidget);
    expect(find.text('Cases by court'), findsOneWidget);
    expect(find.text(isolated('Synthetic High Court')), findsOneWidget);
    expect(
      find.text('2 cases\u00A0· ${isolated('Rs.\u00A060,000')}'),
      findsOneWidget,
    );
    // A case saved without a court.
    expect(find.text('No court saved'), findsOneWidget);
  });

  testWidgets('says when no case has a fee to average', (tester) async {
    repo.summary_ = const EarningsSummary(entries: [_free]);
    await start(tester);

    await chooseFromMenu(tester, 'Average fee and courts');
    expect(find.text('No fee yet'), findsOneWidget);
  });

  testWidgets('Earnings uses the branded heading row without a back arrow', (
    tester,
  ) async {
    await start(tester);

    expect(find.byType(FieldRow), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('the period filter reloads for this month', (tester) async {
    repo.summary_ = const EarningsSummary(entries: [_received]);
    await start(tester);

    await tapText(tester, 'Month');

    expect(repo.periods.last, EarningsPeriod.thisMonth);
  });

  testWidgets('Mark Paid asks first, then shows what the server holds', (
    tester,
  ) async {
    repo.summary_ = const EarningsSummary(entries: [_owed]);
    await start(tester);

    await chooseFromMenu(tester, 'Payments');
    await tapText(tester, 'Mark Paid');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Mark this fee as paid?'), findsOneWidget);
    expect(
      find.text(
        'Rs.\u00A012,000 will be recorded as received. This cannot be undone.',
      ),
      findsOneWidget,
    );
    expect(payments.paid, isEmpty);

    repo.summary_ = const EarningsSummary(
      entries: [
        FeeEntry(
          caseId: 'c2',
          title: 'Synthetic unpaid case',
          clientName: 'Sara Khan',
          amountPaisa: 1200000,
          status: FeeStatus.paid,
        ),
      ],
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Mark Paid').last);
    await settle(tester);

    expect(payments.paid, [('first', 'c2')]);
    expect(find.text('Fee marked as paid.'), findsOneWidget);
    expect(repo.periods, hasLength(2));
    await chooseFromMenu(tester, 'Payments');
    expect(find.text('No pending payments.'), findsOneWidget);
  });

  testWidgets('two cases of one client can be told apart', (tester) async {
    repo.summary_ = const EarningsSummary(
      entries: [
        _owed,
        FeeEntry(
          caseId: 'c5',
          title: 'Synthetic second case',
          clientName: 'Sara Khan',
          amountPaisa: 1200000,
          status: FeeStatus.unpaid,
        ),
      ],
    );
    await start(tester);

    await chooseFromMenu(tester, 'Payments');
    expect(find.text(isolated('Sara Khan')), findsNWidgets(2));
    expect(find.text(isolated('Synthetic unpaid case')), findsOneWidget);
    expect(find.text(isolated('Synthetic second case')), findsOneWidget);
  });

  testWidgets('the months and the case types are drawn from the fees', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    repo.summary_ = EarningsSummary(
      today: DateTime(2026, 12, 23),
      entries: [
        FeeEntry(
          caseId: 'c1',
          title: 'Synthetic paid case',
          clientName: 'Hamza Tariq',
          amountPaisa: 4500000,
          status: FeeStatus.paid,
          court: 'Synthetic High Court',
          caseType: 'family',
          day: DateTime(2026, 11, 2),
        ),
        FeeEntry(
          caseId: 'c2',
          title: 'Synthetic unpaid case',
          clientName: 'Sara Khan',
          amountPaisa: 1200000,
          status: FeeStatus.unpaid,
          court: 'Synthetic Sessions Court',
          caseType: 'family',
          day: DateTime(2026, 11, 9),
        ),
      ],
    );
    await start(tester);

    expect(find.text('Money by month'), findsOneWidget);
    expect(find.text('Sep'), findsOneWidget);
    expect(find.text('Dec'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'November 2026: Paid Rs.\u00A045,000, Due Rs.\u00A012,000',
      ),
      findsOneWidget,
    );
    expect(find.text('Cases by practice area'), findsOneWidget);
    expect(
      find.text('2 cases\u00A0· ${isolated('Rs.\u00A057,000')}'),
      findsOneWidget,
    );
    await chooseFromMenu(tester, 'Average fee and courts');
    expect(
      find.text('1 case\u00A0· ${isolated('Rs.\u00A045,000')}'),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(5, 5));
    await waitForMotion(tester);

    // One month alone has nothing to compare it with.
    await tapText(tester, 'Month');
    expect(find.text('Money by month'), findsNothing);
    expect(find.text('Cases by practice area'), findsOneWidget);
    semantics.dispose();
  });
}
