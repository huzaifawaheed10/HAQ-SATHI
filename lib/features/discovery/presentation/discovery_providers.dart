import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/device_services.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../data/supabase_lawyer_directory.dart';
import '../domain/lawyer.dart';

final lawyerDirectoryProvider = Provider<LawyerDirectory>(
  (ref) => SupabaseLawyerDirectory(ref.watch(supabaseClientProvider)),
);

final practiceAreasProvider = FutureProvider<List<PracticeArea>>(
  (ref) => ref.watch(lawyerDirectoryProvider).practiceAreas(),
);

final listedLawyersProvider = FutureProvider<List<Lawyer>>(
  (ref) => ref.watch(lawyerDirectoryProvider).listed(),
);

final lawyerFilterProvider =
    NotifierProvider<LawyerFilterController, LawyerFilter>(
      LawyerFilterController.new,
    );

class LawyerFilterController extends Notifier<LawyerFilter> {
  @override
  LawyerFilter build() => LawyerFilter(city: ref.read(settingsProvider).city);

  void apply(LawyerFilter filter) => state = filter;

  Future<void> chooseCity(String? city) async {
    ref.read(liveLocationProvider.notifier).clear();
    state = state.withCity(city);
    await ref.read(settingsProvider.notifier).setCity(city);
  }
}

/// The citizen's position for this app run only.
final liveLocationProvider = NotifierProvider<LiveLocation, GeoPoint?>(
  LiveLocation.new,
);

class LiveLocation extends Notifier<GeoPoint?> {
  @override
  GeoPoint? build() => null;

  Future<LocationResult> locate() async {
    final (result, point) = await ref.read(locationServiceProvider).current();
    state = point;
    return result;
  }

  void clear() => state = null;
}

final rankedLawyersProvider = Provider<AsyncValue<List<RankedLawyer>>>((ref) {
  final filter = ref.watch(lawyerFilterProvider);
  final origin = ref.watch(liveLocationProvider);
  return ref
      .watch(listedLawyersProvider)
      .whenData((lawyers) => rankLawyers(lawyers, filter, origin: origin));
});
