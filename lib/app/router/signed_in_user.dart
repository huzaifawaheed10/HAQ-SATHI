import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/account/presentation/account_resolution_controller.dart';
import '../../features/auth/presentation/authentication_controller.dart';
import '../../features/auth/presentation/authentication_state.dart';
import 'route_access.dart';

// What a screen loads for a person depends on one of these ids, not on the
// session or the account itself. A session that was renewed and an account
// that did not change give the same id, so nothing is loaded again and what
// was typed stays.

/// The signed-in user, or null.
final signedInUserProvider = Provider<String?>(
  (ref) => switch (ref.watch(authenticationControllerProvider)) {
    AuthenticationAuthenticated(:final identity) => identity.userId,
    _ => null,
  },
);

/// The signed-in user while the account may use the citizen's screens.
final citizenOwnerProvider = Provider<String?>(
  (ref) => citizenProfileOwner(
    ref.watch(accountResolutionProvider),
    ref.watch(authenticationControllerProvider),
  ),
);

/// The signed-in user while the account may use the lawyer's screens.
final lawyerOwnerProvider = Provider<String?>(
  (ref) => lawyerProfileOwner(
    ref.watch(accountResolutionProvider),
    ref.watch(authenticationControllerProvider),
  ),
);

/// The signed-in user while the account may use the administrator's screens.
final adminOwnerProvider = Provider<String?>(
  (ref) => adminReviewOwner(
    ref.watch(accountResolutionProvider),
    ref.watch(authenticationControllerProvider),
  ),
);
