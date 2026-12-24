import 'package:haqsathi/features/admin/domain/suspended_lawyer.dart';

final class NobodySuspended implements SuspendedLawyersRepository {
  @override
  Future<List<SuspendedLawyer>> suspended(String adminId) async => const [];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
