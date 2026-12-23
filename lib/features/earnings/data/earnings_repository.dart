import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../cases/domain/case_fee.dart';
import '../domain/earnings.dart';

final earningsRepositoryProvider = Provider<EarningsRepository>(
  (ref) => SupabaseEarningsRepository(ref.watch(supabaseClientProvider)),
);

/// The fees of the lawyer's cases, as get_my_cases returns them.
final class SupabaseEarningsRepository implements EarningsRepository {
  const SupabaseEarningsRepository(this.client, {this.now = DateTime.now});
  final SupabaseClient client;
  final DateTime Function() now;

  static const _timeout = Duration(seconds: 15);

  /// Pakistan's time is five hours ahead of UTC all year.
  static const _pakistan = Duration(hours: 5);

  Future<List<Map<String, dynamic>>> _read(
    String lawyerId,
    PostgrestTransformBuilder<List<Map<String, dynamic>>> query,
  ) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != lawyerId) {
      throw StateError('Session unavailable');
    }
    final rows = await query
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: _timeout);
    if (client.auth.currentSession?.user.id != lawyerId) {
      throw StateError('Session changed');
    }
    return rows;
  }

  @override
  Future<EarningsSummary> summary(
    String lawyerId,
    EarningsPeriod period,
  ) async {
    final cases = await _read(
      lawyerId,
      client
          .rpc<dynamic>('get_my_cases', params: const {}, get: true)
          .select(
            'case_id,title,client_name,fee_amount_paisa,payment_status,'
            'paid_at,created_at',
          ),
    );
    if (cases.isEmpty) return const EarningsSummary(entries: []);
    // A case keeps this row after its sharing is withdrawn.
    final shares = await _read(
      lawyerId,
      client
          .from('case_shares')
          .select('case_id')
          .eq('lawyer_user_id', lawyerId),
    );
    final shared = {for (final row in shares) row['case_id']};
    return EarningsSummary(
      entries: [
        for (final row in cases)
          if (_entry(row, shared) case (final entry, final day)
              when period == EarningsPeriod.allTime || _isThisMonth(day))
            entry,
      ],
    );
  }

  /// The fee in [row], and the time that decides which month it counts in.
  static (FeeEntry, DateTime) _entry(
    Map<String, dynamic> row,
    Set<Object?> shared,
  ) {
    final status = FeeStatus.parse(row['payment_status']);
    if (status == null) throw const FormatException('Invalid fee');
    final day = status == FeeStatus.paid ? row['paid_at'] : row['created_at'];
    return (
      FeeEntry(
        caseId: row['case_id'] as String,
        title: row['title'] as String,
        clientName: row['client_name'] as String,
        amountPaisa: row['fee_amount_paisa'] as int,
        status: status,
        shared: shared.contains(row['case_id']),
      ),
      DateTime.parse(day as String),
    );
  }

  bool _isThisMonth(DateTime time) {
    final there = time.toUtc().add(_pakistan);
    final today = now().toUtc().add(_pakistan);
    return there.year == today.year && there.month == today.month;
  }
}
