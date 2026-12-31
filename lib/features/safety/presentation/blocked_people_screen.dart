import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/safety_repository.dart';
import '../domain/safety.dart';

final _blockedProvider = FutureProvider.autoDispose<List<BlockedPerson>>((
  ref,
) async {
  final owner = ref.watch(signedInUserProvider);
  if (owner == null) throw const SafetyFailure(SafetyProblem.refused);
  return ref.watch(safetyRepositoryProvider).blocked(owner);
}, retry: (_, _) => null);

/// Whom the signed-in person has blocked, with a way back.
class BlockedPeopleScreen extends ConsumerWidget {
  const BlockedPeopleScreen({super.key});

  Future<void> _unblock(
    BuildContext context,
    WidgetRef ref,
    String userId,
  ) async {
    final text = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final owner = ref.read(signedInUserProvider);
    if (owner == null) return;
    try {
      await ref.read(safetyRepositoryProvider).unblock(owner, userId);
    } on SafetyFailure {
      messenger.showSnackBar(SnackBar(content: Text(text.unblockFailed)));
    }
    if (context.mounted) ref.invalidate(_blockedProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final people = ref.watch(_blockedProvider);
    return EntryPage(
      title: text.blockedPeople,
      showBackButton: true,
      children: [
        ...people.when(
          skipLoadingOnRefresh: !people.hasError,
          loading: () => [const LinearProgressIndicator()],
          error: (_, _) => [
            HaqActionNotice(
              message: text.blockedPeopleError,
              actionLabel: text.retry,
              onAction: () => ref.invalidate(_blockedProvider),
            ),
          ],
          data: (list) => [
            if (list.isEmpty) HaqSection(child: Text(text.blockedNobody)),
            for (final person in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: HaqSection(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          isolated(person.name ?? text.blockedNoName),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => _unblock(context, ref, person.userId),
                        child: Text(text.unblock),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
