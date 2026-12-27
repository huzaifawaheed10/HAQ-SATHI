import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/request_follow_up_repository.dart';

/// Whether the citizen has a request to this lawyer that is still open.
/// When it cannot be told, the server refuses a second one itself.
final openRequestProvider = FutureProvider.autoDispose
    .family<bool, ({String owner, String lawyerId})>((ref, key) async {
      try {
        return await ref
            .watch(requestFollowUpRepositoryProvider)
            .hasOpenRequest(key.owner, key.lawyerId);
      } catch (_) {
        return false;
      }
    });
