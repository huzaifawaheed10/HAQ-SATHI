import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/domain/session.dart';
import '../../auth/presentation/session_providers.dart';
import '../../cases/domain/legal_case.dart';
import '../../cases/presentation/case_providers.dart';
import '../../cases/presentation/cases_screen.dart';
import '../../requests/presentation/consultation_widgets.dart';
import 'profile_providers.dart';
import 'settings_widgets.dart';

/// Everything currently shared, each with a way to stop it. Works while
/// suspended or before accepting new consent.
class SharingList extends ConsumerWidget {
  const SharingList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return AsyncView(
      value: ref.watch(activeSharingProvider),
      onRetry: () => ref.invalidate(activeSharingProvider),
      builder: (items) => items.isEmpty
          ? MessageState(icon: LucideIcons.lock, title: l.nothingShared)
          : Column(
              spacing: 12,
              children: [
                for (final item in items)
                  HaqCard.column(
                    title: item.kind == SharingKind.phone
                        ? l.sharedPhoneWith(item.name)
                        : l.sharedCaseWith(item.name),
                    children: [
                      Text(
                        l.since(context.date(item.since)),
                        style: context.text.bodySmall,
                      ),
                      ActionButton(
                        l.stopSharing,
                        tone: ActionTone.dangerSoft,
                        onPressed: () async {
                          if (item.kind == SharingKind.phone) {
                            await withdrawPhone(context, ref, item.relatedId);
                          } else if (await withdrawCase(
                            context,
                            ref,
                            item.relatedId,
                          )) {
                            ref.invalidate(myCasesProvider);
                          }
                          ref.invalidate(activeSharingProvider);
                        },
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class SharingScreen extends StatelessWidget {
  const SharingScreen({super.key});

  @override
  Widget build(BuildContext context) => HaqScaffold(
    title: context.l10n.sharingControls,
    children: [InfoNote(context.l10n.sharingIntro), const SharingList()],
  );
}

class SuspendedLawyerScreen extends ConsumerWidget {
  const SuspendedLawyerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final status = ref.watch(sessionProvider).value?.status?.lawyerStatus;
    final reason = ref.watch(myApplicationProvider).value?.suspensionReason;
    return HaqScaffold(
      title: l.suspendedTitle,
      onRefresh: () async => ref.invalidate(sessionProvider),
      children: [
        if (status == LawyerStatus.suspended)
          InfoNote(l.suspendedBody(reason ?? ''), warning: true),
        Text(l.sharingControls, style: context.text.titleSmall),
        const SharingList(),
        const DisplaySettingsCard(),
        const AccountActionsCard(),
      ],
    );
  }
}
