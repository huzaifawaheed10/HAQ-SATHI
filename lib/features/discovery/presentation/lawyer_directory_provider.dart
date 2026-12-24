import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../profile/presentation/citizen_profile_controller.dart';
import '../data/supabase_lawyer_directory_repository.dart';
import '../domain/lawyer_directory.dart';

final directoryOwnerProvider = Provider<String?>(
  (ref) => citizenProfileOwner(
    ref.watch(accountResolutionProvider),
    ref.watch(authenticationControllerProvider),
  ),
);

/// The city a citizen without a saved one chose on Find a lawyer. It only puts
/// that city's lawyers first and is forgotten when the app closes.
final chosenCityProvider = NotifierProvider.family<ChosenCity, String, String>(
  ChosenCity.new,
);

final class ChosenCity extends Notifier<String> {
  ChosenCity(this.owner);
  final String owner;

  @override
  String build() => '';

  void choose(String city) => state = city.trim();
}

final lawyerDirectoryProvider = FutureProvider.autoDispose
    .family<DirectoryPage, ({String owner, DirectoryQuery query})>((
      ref,
      args,
    ) async {
      if (ref.watch(directoryOwnerProvider) != args.owner) {
        throw StateError('Directory unavailable');
      }
      final (:waiting, :city) = ref.watch(
        citizenProfileControllerProvider.select(
          (state) => (
            waiting: state is ProfileLoading,
            city: state is ProfileReady ? state.profile.city : null,
          ),
        ),
      );
      // The search starts again once the city is known, so that the list does
      // not change its order after it has appeared.
      if (waiting) return Completer<DirectoryPage>().future;
      return ref
          .watch(lawyerDirectoryRepositoryProvider)
          .search(
            args.owner,
            args.query,
            homeCity: switch (city?.trim()) {
              null || '' => switch (ref.watch(chosenCityProvider(args.owner))) {
                '' => null,
                final chosen => chosen,
              },
              _ => city,
            },
          );
    }, retry: (_, _) => null);

final lawyerPortfolioProvider = FutureProvider.autoDispose
    .family<LawyerPortfolio?, ({String owner, String lawyerId})>((
      ref,
      args,
    ) async {
      if (ref.watch(directoryOwnerProvider) != args.owner) {
        throw StateError('Portfolio unavailable');
      }
      return ref
          .watch(lawyerPortfolioRepositoryProvider)
          .loadPortfolio(args.owner, args.lawyerId);
    }, retry: (_, _) => null);
