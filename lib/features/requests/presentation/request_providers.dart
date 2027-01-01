import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/presentation/session_providers.dart';
import '../data/supabase_consultation_repository.dart';
import '../domain/consultation.dart';

final consultationRepositoryProvider = Provider<ConsultationRepository>(
  (ref) => SupabaseConsultationRepository(ref.watch(supabaseClientProvider)),
);

final consultationsProvider = FutureProvider<List<Consultation>>((ref) async {
  if (ref.watch(userIdProvider) == null) return const [];
  return ref.watch(consultationRepositoryProvider).mine();
});
