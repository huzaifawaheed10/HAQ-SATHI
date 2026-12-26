import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../data/supabase_notices_repository.dart';
import '../domain/notice.dart';

final noticesProvider = FutureProvider.autoDispose.family<List<Notice>, String>(
  (ref, owner) {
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

/// The bell that opens the notices, with the number of new ones.
class NoticesButton extends ConsumerWidget {
  const NoticesButton({super.key, required this.owner, this.lawyer = false});
  final String owner;
  final bool lawyer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ur = isUrduContext(context);
    final notices = ref.watch(noticesProvider(owner)).value ?? const [];
    final count = notices.where((notice) => notice.isNew).length;
    return IconButton(
      onPressed: () =>
          context.push(lawyer ? lawyerNoticesPath : citizenNoticesPath),
      tooltip: switch (count) {
        0 => ur ? 'اطلاعات' : 'Notices',
        _ => ur ? 'اطلاعات، $count نئی' : 'Notices, $count new',
      },
      color: HaqPalette.of(context).green,
      icon: Badge(
        // Inside the button: the number keeps clear of its edge.
        offset: const Offset(2, 0),
        // A digit needs no room for Urdu letters.
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          height: 1.3,
        ),
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: const Icon(Icons.notifications_none),
      ),
    );
  }
}
