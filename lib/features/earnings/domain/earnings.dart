enum EarningsPeriod { allTime, thisMonth }

/// One fee the lawyer entered. Amounts are whole PKR.
final class FeeEntry {
  const FeeEntry({
    required this.id,
    required this.clientLabel,
    required this.amount,
    required this.paid,
    this.isFree = false,
  });

  final String id;
  final String clientLabel;
  final int amount;
  final bool paid;
  final bool isFree;
}

final class EarningsSummary {
  const EarningsSummary({required this.entries});

  final List<FeeEntry> entries;

  int get received =>
      entries.where((e) => e.paid).fold(0, (sum, e) => sum + e.amount);
  int get stillToReceive => entries
      .where((e) => !e.paid && !e.isFree)
      .fold(0, (sum, e) => sum + e.amount);
  int get completedCases => entries.where((e) => e.paid || e.isFree).length;
  int get totalCases => entries.length;
  int get freeCases => entries.where((e) => e.isFree).length;

  /// Unpaid, non-free fees: the same cases as the pending list.
  int get pendingCases => entries.where((e) => !e.paid && !e.isFree).length;
}

abstract interface class EarningsRepository {
  Future<EarningsSummary> summary(String lawyerId, EarningsPeriod period);
  Future<void> markPaid(String lawyerId, FeeEntry entry);
}
