import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/presentation/session_providers.dart';
import '../../discovery/domain/lawyer.dart';
import '../data/supabase_profile_repository.dart';
import '../domain/profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)),
);

final myProfileProvider = FutureProvider<BasicProfile?>((ref) async {
  final userId = ref.watch(userIdProvider);
  return userId == null
      ? null
      : ref.watch(profileRepositoryProvider).basic(userId);
});

final myContactsProvider = FutureProvider<Contacts?>((ref) async {
  return ref.watch(userIdProvider) == null
      ? null
      : ref.watch(profileRepositoryProvider).contacts();
});

final myApplicationProvider = FutureProvider<LawyerApplication?>((ref) async {
  return ref.watch(userIdProvider) == null
      ? null
      : ref.watch(profileRepositoryProvider).application();
});

final myLawyerProfileProvider = FutureProvider<Lawyer?>((ref) async {
  final userId = ref.watch(userIdProvider);
  return userId == null
      ? null
      : ref.watch(profileRepositoryProvider).lawyer(userId);
});
