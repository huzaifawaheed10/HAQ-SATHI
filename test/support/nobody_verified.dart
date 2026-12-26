import 'package:haqsathi/features/admin/domain/verified_lawyer.dart';

final class NobodyVerified implements VerifiedLawyersRepository {
  @override
  Future<List<VerifiedLawyer>> verified(String adminId) async => const [];

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
