import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/lawyer_case_draft.dart';

final lawyerCaseRepositoryProvider = Provider<LawyerCaseRepository>(
  (ref) => const NotConnectedLawyerCaseRepository(),
);

/// Fails explicitly until a server write path exists for cases.
final class NotConnectedLawyerCaseRepository implements LawyerCaseRepository {
  const NotConnectedLawyerCaseRepository();

  @override
  Future<void> create(String lawyerId, NewCaseDraft draft) =>
      Future.error(const CaseNotConnected());
}
