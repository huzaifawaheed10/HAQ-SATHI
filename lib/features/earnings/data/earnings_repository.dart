import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/earnings.dart';

final earningsRepositoryProvider = Provider<EarningsRepository>(
  (ref) => const NotConnectedEarningsRepository(),
);

/// Raised when the earnings backend does not exist yet.
final class EarningsNotConnected implements Exception {
  const EarningsNotConnected();
}

/// Fails explicitly. Figures must come from fees the lawyer enters, never
/// from placeholder numbers.
final class NotConnectedEarningsRepository implements EarningsRepository {
  const NotConnectedEarningsRepository();

  @override
  Future<EarningsSummary> summary(String lawyerId, EarningsPeriod period) =>
      Future.error(const EarningsNotConnected());

  @override
  Future<void> markPaid(String lawyerId, FeeEntry entry) =>
      Future.error(const EarningsNotConnected());
}
