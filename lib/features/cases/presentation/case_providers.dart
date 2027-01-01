import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/domain/session.dart';
import '../../auth/presentation/session_providers.dart';
import '../data/supabase_case_repository.dart';
import '../domain/legal_case.dart';

final caseRepositoryProvider = Provider<CaseRepository>(
  (ref) => SupabaseCaseRepository(ref.watch(supabaseClientProvider)),
);

final myCasesProvider = FutureProvider<List<LegalCase>>((ref) async {
  final session = await ref.watch(sessionProvider.future);
  if (session?.status?.lawyerStatus != LawyerStatus.verified) return const [];
  return ref.watch(caseRepositoryProvider).mine();
});

final sharedCasesProvider = FutureProvider<List<SharedCase>>((ref) async {
  if (ref.watch(userIdProvider) == null) return const [];
  return ref.watch(caseRepositoryProvider).sharedWithMe();
});

final caseUpdatesProvider = FutureProvider.autoDispose
    .family<List<CaseUpdate>, String>((ref, caseId) async {
      if (ref.watch(userIdProvider) == null) return const [];
      return ref.watch(caseRepositoryProvider).updates(caseId);
    });

final activeSharingProvider = FutureProvider.autoDispose<List<ActiveSharing>>((
  ref,
) async {
  if (ref.watch(userIdProvider) == null) return const [];
  return ref.watch(caseRepositoryProvider).activeSharing();
});
