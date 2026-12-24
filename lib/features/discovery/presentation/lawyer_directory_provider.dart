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
            homeCity: (city?.trim() ?? '').isEmpty ? null : city,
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
