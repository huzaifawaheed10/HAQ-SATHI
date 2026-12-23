import '../../cases/domain/case_fee.dart';

enum EarningsPeriod { allTime, thisMonth }

/// The fee the lawyer entered for one case.
final class FeeEntry {
  const FeeEntry({
    required this.caseId,
    required this.title,
    required this.clientName,
    required this.amountPaisa,
    required this.status,
    this.shared = false,
  });

  final String caseId;
  final String title;
  final String clientName;

  /// 100 paisa are one rupee.
  final int amountPaisa;
  final FeeStatus status;

  /// Whether the case was ever shared with a client. Changes to shared cases
  /// are not available yet.
  final bool shared;

  bool get paid => status == FeeStatus.paid;
  bool get isFree => status == FeeStatus.free;
  bool get pending => status == FeeStatus.unpaid;
}

final class EarningsSummary {
  const EarningsSummary({required this.entries});

  final List<FeeEntry> entries;

  static int _sum(Iterable<FeeEntry> fees) =>
      fees.fold(0, (sum, fee) => sum + fee.amountPaisa);

  int get receivedPaisa => _sum(entries.where((e) => e.paid));
  int get stillToReceivePaisa => _sum(entries.where((e) => e.pending));
  int get completedCases => entries.where((e) => e.paid || e.isFree).length;
  int get totalCases => entries.length;
  int get freeCases => entries.where((e) => e.isFree).length;

  /// Unpaid, non-free fees: the same cases as the pending list.
  int get pendingCases => entries.where((e) => e.pending).length;
}

/// The fees of the lawyer's cases. Figures come only from what the lawyer
/// entered.
abstract interface class EarningsRepository {
  /// This month counts a payment by the day it was received and any other fee
  /// by the day its case was added, in Pakistan's time.
  Future<EarningsSummary> summary(String lawyerId, EarningsPeriod period);
}
