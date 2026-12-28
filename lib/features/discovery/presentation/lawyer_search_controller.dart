import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/settings/location_choice.dart';
import '../../../core/places/distance.dart';
import '../../../core/platform/phone_location.dart';
import '../data/saved_filters.dart';
import '../domain/lawyer_search.dart';
import 'lawyer_directory_provider.dart';

/// How a citizen looks for a lawyer at the moment.
final class LawyerSearch {
  const LawyerSearch({
    this.filters = const LawyerFilters(),
    this.city,
    this.place,
    this.locating = false,
    this.problem,
  });
  final LawyerFilters filters;

  /// The city chosen for this search, and '' for all cities. Null is the city
  /// of the profile.
  final String? city;

  /// Where the citizen is, after they tapped "Near Me". Only in memory.
  final MapPoint? place;
  final bool locating;

  /// Why "Near Me" did not work.
  final LocationProblem? problem;
}

final lawyerSearchProvider =
    NotifierProvider<LawyerSearchController, LawyerSearch>(
      LawyerSearchController.new,
    );

final class LawyerSearchController extends Notifier<LawyerSearch> {
  int _reading = 0;

  @override
  LawyerSearch build() {
    // Another person starts from the beginning.
    ref.watch(directoryOwnerProvider);
    ref.onDispose(() => _reading++);
    return const LawyerSearch();
  }

  void apply(LawyerFilters filters) => state = LawyerSearch(
    filters: filters,
    city: state.city,
    place: state.place,
  );

  /// Counts by city again, without distances.
  void chooseCity(String city) {
    _reading++;
    state = LawyerSearch(
      filters: state.filters.copyWith(maximumKm: () => null),
      city: city,
    );
  }

  /// Reads where the phone is, once. The answer is what went wrong. With
  /// [remember] the pages of the search show it as well.
  Future<LocationProblem?> nearMe({bool remember = true}) async {
    final before = state;
    final reading = ++_reading;
    state = LawyerSearch(
      filters: before.filters,
      city: before.city,
      place: before.place,
      locating: true,
      // The page stays as it is until the answer is there.
      problem: before.problem,
    );
    MapPoint? place;
    LocationProblem? problem;
    if (await ref.read(useLocationProvider.notifier).allowed()) {
      if (!ref.mounted) return null;
      try {
        place = await ref.read(phoneLocationProvider).read();
      } on LocationUnavailable catch (error) {
        problem = error.problem;
      }
    } else {
      problem = LocationProblem.off;
    }
    if (!ref.mounted || reading != _reading) return problem;
    state = LawyerSearch(
      filters: state.filters,
      city: before.city,
      place: place ?? before.place,
      problem: remember ? problem : null,
    );
    return problem;
  }

  /// Allows the location in the app and reads it. What the phone does not
  /// allow is changed in its settings, which open then.
  Future<LocationProblem?> turnOn({bool remember = true}) async {
    ref.read(useLocationProvider.notifier).select(true);
    final problem = await nearMe(remember: remember);
    if (problem != null && problem != LocationProblem.notFound) {
      await ref.read(phoneLocationProvider).openSettings(problem);
    }
    return problem;
  }
}

/// The last filters that were applied, the newest first.
final savedFiltersProvider =
    NotifierProvider.autoDispose<SavedFiltersController, List<LawyerFilters>>(
      SavedFiltersController.new,
    );

final class SavedFiltersController extends Notifier<List<LawyerFilters>> {
  static const _most = 3;

  @override
  List<LawyerFilters> build() {
    _load(ref);
    return const [];
  }

  Future<void> _load(Ref scope) async {
    final saved = await scope.read(savedFiltersStoreProvider).read();
    if (scope.mounted && state.isEmpty) state = saved.take(_most).toList();
  }

  Future<void> keep(LawyerFilters filters) async {
    if (filters.isEmpty) return;
    state = [
      filters,
      for (final one in state)
        if (one != filters) one,
    ].take(_most).toList();
    await ref.read(savedFiltersStoreProvider).write(state);
  }
}
