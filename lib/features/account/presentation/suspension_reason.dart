import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../core/text/bidi_isolate.dart';
import '../data/suspension_reason_repository.dart';

final _reasonProvider = FutureProvider.autoDispose<String?>((ref) async {
  final owner = ref.watch(signedInUserProvider);
  if (owner == null) return null;
  return ref.watch(suspensionReasonRepositoryProvider).reason(owner);
}, retry: (_, _) => null);

/// What the administrator wrote. Nothing while it cannot be read.
class SuspensionReason extends ConsumerWidget {
  const SuspensionReason({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reason = ref.watch(_reasonProvider).value;
    if (reason == null) return const SizedBox.shrink();
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text('${ur ? 'وجہ:' : 'Reason:'} ${isolated(reason)}'),
    );
  }
}
