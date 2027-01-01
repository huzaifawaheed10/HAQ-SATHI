import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/earnings.dart';

final class SupabaseEarningsRepository implements EarningsRepository {
  const SupabaseEarningsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Earnings> fetch(EarningsPeriod period) => guardRemote(
    () async => parseEarnings(
      await _client.rpc<Map<String, dynamic>>(
        'get_my_earnings',
        params: {'p_period': period.name},
      ),
    ),
  );
}

Earnings parseEarnings(Map<String, dynamic> json) {
  List<Map<String, dynamic>> rows(String key) =>
      (json[key] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
  return Earnings(
    receivedPaisa: json['received_paisa'] as int,
    outstandingPaisa: json['outstanding_paisa'] as int,
    totalPaisa: json['total_paisa'] as int,
    averageFeePaisa: json['average_fee_paisa'] as int,
    totalCases: json['total_cases'] as int,
    completedCases: json['completed_cases'] as int,
    pendingCases: json['pending_cases'] as int,
    freeCases: json['free_cases'] as int,
    byType: [
      for (final row in rows('by_type'))
        CaseGroup(
          name: row['case_type'] as String,
          cases: row['cases'] as int,
          feesPaisa: row['fees_paisa'] as int,
        ),
    ],
    byCourt: [
      for (final row in rows('by_court'))
        CaseGroup(name: row['court'] as String, cases: row['cases'] as int),
    ],
    byMonth: [
      for (final row in rows('by_month'))
        MonthTotals(
          month: DateTime.parse('${row['month']}-01'),
          receivedPaisa: row['received_paisa'] as int,
          outstandingPaisa: row['outstanding_paisa'] as int,
        ),
    ],
  );
}
