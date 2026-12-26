import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/cases/domain/case_fee.dart';
import 'package:haqsathi/features/earnings/domain/earnings.dart';

FeeEntry _fee(
  FeeStatus status,
  int paisa, {
  String type = 'civil',
  String court = '',
  DateTime? day,
}) => FeeEntry(
  caseId: 'c',
  title: 't',
  clientName: 'n',
  amountPaisa: paisa,
  status: status,
  caseType: type,
  court: court,
  day: day,
);

void main() {
  test('the last four months go over the new year, with paid and due', () {
    final months = EarningsSummary(
      today: DateTime(2027, 2, 3),
      entries: [
        _fee(FeeStatus.paid, 300, day: DateTime(2026, 12, 31)),
        _fee(FeeStatus.paid, 200, day: DateTime(2026, 12, 1)),
        _fee(FeeStatus.unpaid, 50, day: DateTime(2027, 2, 1)),
        _fee(FeeStatus.free, 0, day: DateTime(2027, 2, 1)),
        // Too old, and the same month of another year.
        _fee(FeeStatus.paid, 900, day: DateTime(2026, 10, 31)),
        _fee(FeeStatus.paid, 900, day: DateTime(2026, 2, 3)),
      ],
    ).months;

    expect(
      [for (final m in months) (m.month.year, m.month.month)],
      [(2026, 11), (2026, 12), (2027, 1), (2027, 2)],
    );
    expect([for (final m in months) m.paidPaisa], [0, 500, 0, 0]);
    expect([for (final m in months) m.duePaisa], [0, 0, 0, 50]);
  });

  test('case types are counted, the most cases first', () {
    final types = EarningsSummary(
      entries: [
        _fee(FeeStatus.free, 0, type: 'property'),
        _fee(FeeStatus.paid, 100, type: 'family'),
        _fee(FeeStatus.unpaid, 20, type: 'family'),
        _fee(FeeStatus.unpaid, 5, type: 'criminal'),
      ],
    ).caseTypes;

    expect(types, [
      (type: 'family', cases: 2, feePaisa: 120),
      (type: 'criminal', cases: 1, feePaisa: 5),
      (type: 'property', cases: 1, feePaisa: 0),
    ]);
    expect(const EarningsSummary(entries: []).months, isEmpty);
  });

  test('the average fee is of the cases that have a fee', () {
    EarningsSummary of(List<FeeEntry> entries) =>
        EarningsSummary(entries: entries);

    expect(
      of([
        _fee(FeeStatus.paid, 100),
        _fee(FeeStatus.unpaid, 201),
        _fee(FeeStatus.free, 0),
        _fee(FeeStatus.unpaid, 0),
      ]).averageFeePaisa,
      151,
    );
    expect(of([_fee(FeeStatus.free, 0)]).averageFeePaisa, isNull);
    expect(of([]).averageFeePaisa, isNull);
  });

  test('courts are counted as one however they were typed', () {
    final courts = EarningsSummary(
      entries: [
        _fee(FeeStatus.paid, 100, court: 'Family Court Lahore'),
        _fee(FeeStatus.unpaid, 20, court: ' family court  lahore '),
        _fee(FeeStatus.free, 0, court: 'Sessions Court'),
      ],
    ).courts;

    expect(
      [for (final c in courts) (c.name, c.cases, c.feePaisa)],
      [('Family Court Lahore', 2, 120), ('Sessions Court', 1, 0)],
    );
  });
}
