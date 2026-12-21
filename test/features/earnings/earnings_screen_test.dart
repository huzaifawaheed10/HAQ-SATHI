import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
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
  final paid = <String>[];

  @override
  Future<EarningsSummary> summary(
    String lawyerId,
    EarningsPeriod period,
  ) async {
    periods.add(period);
    if (error case final failure?) throw failure;
    return hold == null ? summary_ : hold!.future;
  }

  @override
  Future<void> markPaid(String lawyerId, FeeEntry entry) async {
    paid.add(entry.id);
  }
}

const _received = FeeEntry(
  id: 'f1',
  clientLabel: 'Hamza Tariq',
  amount: 45000,
  paid: true,
);
const _owed = FeeEntry(
  id: 'f2',
  clientLabel: 'Sara Khan',
  amount: 12000,
  paid: false,
);
const _free = FeeEntry(
  id: 'f3',
  clientLabel: 'Pro bono client',
  amount: 0,
  paid: false,
  isFree: true,
);

void main() {
  late FakeCitizenSession auth;
  late FakeEarnings repo;

  setUp(() {
    auth = FakeCitizenSession();
    repo = FakeEarnings();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester, {bool connected = true}) =>
      pumpFeature(
        tester,
        screen: const EarningsScreen(),
        overrides: [
          ...signedInOverrides(auth),
          earningsRepositoryProvider.overrideWithValue(
            connected ? repo : const NotConnectedEarningsRepository(),
          ),
        ],
      );

  testWidgets('loading shows progress', (tester) async {
    repo.hold = Completer<EarningsSummary>();
    await start(tester);

    expect(find.text('Loading earnings…'), findsOneWidget);
  });

  testWidgets('without a backend the screen says earnings are not connected', (
    tester,
  ) async {
    await start(tester, connected: false);

    expect(find.text('Earnings are not connected yet'), findsOneWidget);
    expect(find.text('Money received'), findsNothing);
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
    expect(find.text('Rs. 45,000'), findsWidgets);
    expect(find.text('Rs. 12,000'), findsWidgets);
    // Completed means paid or free: one paid and one free of three cases.
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('Sara Khan'), findsOneWidget);
    expect(find.text('Free cases'), findsOneWidget);
    // Done / pending / free bar: completed includes the free case.
    expect(find.text('Completed 2'), findsOneWidget);
    expect(find.text('Pending 1'), findsOneWidget);
    expect(find.text('Free 1'), findsOneWidget);
  });

  testWidgets('Earnings uses the branded heading row without a back arrow', (
    tester,
  ) async {
    await start(tester);

    expect(find.byType(EntryScreenHeader), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('the period filter reloads for this month', (tester) async {
    repo.summary_ = const EarningsSummary(entries: [_received]);
    await start(tester);

    await tapText(tester, 'This month');

    expect(repo.periods.last, EarningsPeriod.thisMonth);
  });

  testWidgets('Mark Paid asks for confirmation then records the payment', (
    tester,
  ) async {
    repo.summary_ = const EarningsSummary(entries: [_owed]);
    await start(tester);

    await tapText(tester, 'Mark Paid');
    expect(find.text('Mark this fee as paid?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Mark Paid').last);
    await settle(tester);

    expect(repo.paid, ['f2']);
  });
}
