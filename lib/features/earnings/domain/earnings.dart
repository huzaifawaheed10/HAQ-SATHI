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
    this.caseType = '',
    this.court = '',
    this.day,
  });

  final String caseId;
  final String title;
  final String clientName;

  /// 100 paisa are one rupee.
  final int amountPaisa;
  final FeeStatus status;

  /// A name of `CaseType`, as it was saved.
  final String caseType;

  /// The court as the lawyer typed it.
  final String court;

  /// The day a payment was received, or else the day the case was added, in
  /// Pakistan's time.
  final DateTime? day;

  bool get paid => status == FeeStatus.paid;
  bool get isFree => status == FeeStatus.free;
  bool get pending => status == FeeStatus.unpaid;
}

typedef MonthMoney = ({DateTime month, int paidPaisa, int duePaisa});
typedef CaseTypeTotal = ({String type, int cases, int feePaisa});
typedef CourtTotal = ({String name, int cases, int feePaisa});

final class EarningsSummary {
  const EarningsSummary({required this.entries, this.today});

  final List<FeeEntry> entries;

  /// Today in Pakistan, on which [months] ends.
  final DateTime? today;

  /// The last four months, the oldest first: what was paid in each, and what is
  /// still unpaid of the cases added in it. Empty without [today].
  List<MonthMoney> get months => [
    if (today case final today?)
      for (var back = 3; back >= 0; back--)
        _month(DateTime(today.year, today.month - back)),
  ];

  MonthMoney _month(DateTime month) {
    final fees = entries.where(
      (e) => e.day?.year == month.year && e.day?.month == month.month,
    );
    return (
      month: month,
      paidPaisa: _sum(fees.where((e) => e.paid)),
      duePaisa: _sum(fees.where((e) => e.pending)),
    );
  }

  /// The cases of each type with their fees, the most cases first.
  List<CaseTypeTotal> get caseTypes {
    final byType = <String, List<FeeEntry>>{};
    for (final entry in entries) {
      (byType[entry.caseType] ??= []).add(entry);
    }
    return [
      for (final MapEntry(key: type, value: fees) in byType.entries)
        (type: type, cases: fees.length, feePaisa: _sum(fees)),
    ]..sort((a, b) {
      final most = b.cases.compareTo(a.cases);
      return most != 0 ? most : a.type.compareTo(b.type);
    });
  }

  /// The cases of each court, the most cases first. A court typed with other
  /// capitals or spaces is the same court, under its first spelling.
  List<CourtTotal> get courts {
    final byCourt = <String, List<FeeEntry>>{};
    for (final entry in entries) {
      final key = _spaced(entry.court).toLowerCase();
      (byCourt[key] ??= []).add(entry);
    }
    return [
      for (final fees in byCourt.values)
        (
          name: _spaced(fees.first.court),
          cases: fees.length,
          feePaisa: _sum(fees),
        ),
    ]..sort((a, b) {
      final most = b.cases.compareTo(a.cases);
      return most != 0 ? most : a.name.compareTo(b.name);
    });
  }

  /// The average of the fees there are, to the nearest paisa. Free cases and
  /// cases without a fee are left out. Null when no case has one.
  int? get averageFeePaisa {
    final charged = entries.where((e) => !e.isFree && e.amountPaisa > 0);
    if (charged.isEmpty) return null;
    return (_sum(charged) / charged.length).round();
  }

  static String _spaced(String text) =>
      text.trim().replaceAll(RegExp(r'\s+'), ' ');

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
