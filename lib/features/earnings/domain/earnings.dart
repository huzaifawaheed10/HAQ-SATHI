enum EarningsPeriod { all, month }

final class MonthTotals {
  const MonthTotals({
    required this.month,
    required this.receivedPaisa,
    required this.outstandingPaisa,
  });

  /// First day of an Asia/Karachi calendar month.
  final DateTime month;
  final int receivedPaisa;
  final int outstandingPaisa;
}

final class CaseGroup {
  const CaseGroup({required this.name, required this.cases, this.feesPaisa});

  final String name;
  final int cases;
  final int? feesPaisa;
}

/// Figures calculated by the server from fees the lawyer entered.
final class Earnings {
  const Earnings({
    required this.receivedPaisa,
    required this.outstandingPaisa,
    required this.totalPaisa,
    required this.averageFeePaisa,
    required this.totalCases,
    required this.completedCases,
    required this.pendingCases,
    required this.freeCases,
    required this.byType,
    required this.byCourt,
    required this.byMonth,
  });

  final int receivedPaisa;
  final int outstandingPaisa;
  final int totalPaisa;
  final int averageFeePaisa;
  final int totalCases;
  final int completedCases;
  final int pendingCases;
  final int freeCases;
  final List<CaseGroup> byType;
  final List<CaseGroup> byCourt;
  final List<MonthTotals> byMonth;
}

abstract interface class EarningsRepository {
  Future<Earnings> fetch(EarningsPeriod period);
}
