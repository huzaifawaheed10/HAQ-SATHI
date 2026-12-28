import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../l10n/generated/app_localizations.dart';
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

/// How many notices [owner] has not read yet.
int newNotices(WidgetRef ref, String owner) =>
    (ref.watch(noticesProvider(owner)).value ?? const [])
        .where((notice) => notice.isNew)
        .length;

/// The number of new notices on what leads to them.
class NoticesBadge extends ConsumerWidget {
  const NoticesBadge({super.key, required this.owner, required this.child});
  final String owner;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = newNotices(ref, owner);
    final ltr = Directionality.of(context) == TextDirection.ltr;
    return Badge(
      // Beside the end of a name or an icon, not over it.
      offset: Offset(ltr ? 9 : -9, -7),
      // A digit needs no room for Urdu letters.
      textStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        height: 1.3,
      ),
      isLabelVisible: count > 0,
      label: Semantics(
        label: AppLocalizations.of(context).noticesNew(count),
        excludeSemantics: true,
        child: Text('$count'),
      ),
      child: child,
    );
  }
}
