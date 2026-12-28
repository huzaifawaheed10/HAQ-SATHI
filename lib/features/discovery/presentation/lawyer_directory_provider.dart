import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_access.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../data/supabase_lawyer_directory_repository.dart';
import '../domain/lawyer_directory.dart';

final directoryOwnerProvider = Provider<String?>(
  (ref) => citizenProfileOwner(
    ref.watch(accountResolutionProvider),
    ref.watch(authenticationControllerProvider),
  ),
);

/// Every lawyer that can be found, for the screens that search them.
final lawyerDirectoryProvider = FutureProvider.autoDispose
    .family<LawyerDirectory, String>((ref, owner) async {
      if (ref.watch(directoryOwnerProvider) != owner) {
        throw StateError('Directory unavailable');
      }
      return ref.watch(lawyerDirectoryRepositoryProvider).load(owner);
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
