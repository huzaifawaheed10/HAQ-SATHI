import 'package:haqsathi/features/admin/data/former_suspensions_repository.dart';
import 'package:haqsathi/features/admin/domain/suspended_lawyer.dart';

/// No deleted account with the licence of an applicant was suspended.
final class NobodySuspendedBefore implements FormerSuspensionsRepository {
  @override
  Future<Map<String, FormerSuspension>> load(String owner) async => const {};
}

final class NobodySuspended implements SuspendedLawyersRepository {
  @override
  Future<List<SuspendedLawyer>> suspended(String adminId) async => const [];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
