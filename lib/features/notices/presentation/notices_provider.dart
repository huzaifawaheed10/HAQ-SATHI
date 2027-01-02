import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../core/network/look_again.dart';
import '../data/supabase_notices_repository.dart';
import '../domain/notice.dart';

final noticesProvider = FutureProvider.autoDispose.family<List<Notice>, String>(
  (ref, owner) {
    lookAgain(ref);
    final signedIn =
        ref.watch(citizenOwnerProvider) ?? ref.watch(lawyerOwnerProvider);
    if (signedIn != owner) throw StateError('Account unavailable');
    return ref.watch(noticesRepositoryProvider).load(owner);
  },
  retry: (_, _) => null,
);

/// Calls [onNews] when a notice arrives after the first look at them: what the
/// screen shows is older than that.
void listenForNews(WidgetRef ref, String owner, void Function() onNews) =>
    ref.listen(noticesProvider(owner), (before, now) {
      final known = before?.value;
      final newest = now.value?.firstOrNull?.id;
      if (known != null &&
          newest != null &&
          !known.any((notice) => notice.id == newest)) {
        onNews();
      }
    });

/// How many notices [owner] has not read yet.
int newNotices(WidgetRef ref, String owner) =>
    (ref.watch(noticesProvider(owner)).value ?? const [])
        .where((notice) => notice.isNew)
        .length;
