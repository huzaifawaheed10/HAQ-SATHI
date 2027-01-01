import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../app/widgets/not_government_notice.dart';
import '../../../app/widgets/settings_card.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../account/domain/account_status.dart';
import '../../account/presentation/account_resolution_controller.dart';
import '../../account/presentation/delete_account.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../notices/presentation/notices_badge.dart';
import '../../profile/presentation/citizen_history_screen.dart';

/// Everything that works in HaqSathi and that the design's own pages do not
/// show: notices, blocked people, the legal texts, signing out.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    if (!await LeaveScope.confirm(context, signingOut: true)) return;
    if (!context.mounted) return;
    await ref.read(authenticationControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final citizen = ref.watch(citizenOwnerProvider);
    // An administrator gets no notices and blocks nobody.
    final person = citizen ?? ref.watch(lawyerOwnerProvider);
    return EntryPage(
      title: text.settingsTitle,
      showBackButton: true,
      children: [
        // My Profile has this card for a citizen.
        if (citizen == null) const SettingsCard(),
        HaqSection(
          child: Column(
            children: [
              if (person != null)
                _Notices(
                  person,
                  path: citizen == null
                      ? lawyerNoticesPath
                      : citizenNoticesPath,
                ),
              if (citizen != null) ...[
                _Activity(citizen),
                const _LawyerApplication(),
              ],
              if (person != null)
                HaqLinkRow(
                  icon: HaqIcons.block,
                  label: text.blockedPeople,
                  onTap: () => context.push(blockedPeoplePath),
                ),
              // They need no account, and only a citizen has them in the bar.
              if (citizen == null) ...[
                HaqLinkRow(
                  icon: HaqIcons.chat,
                  label: text.askRights,
                  onTap: () => context.push(citizenRightsPath),
                ),
                HaqLinkRow(
                  icon: HaqIcons.warning,
                  label: text.emergencyGuide,
                  onTap: () => context.push(citizenEmergencyPath),
                ),
              ],
              HaqLinkRow(
                icon: HaqIcons.lock,
                label: text.privacyPolicy,
                onTap: () => context.push(privacyPolicyPath),
              ),
              HaqLinkRow(
                icon: HaqIcons.document,
                label: text.termsTitle,
                onTap: () => context.push(termsPath),
              ),
            ],
          ),
        ),
        const NotGovernmentNotice(),
        OutlinedButton(
          onPressed: () => _signOut(context, ref),
          child: Text(text.signOut),
        ),
        const DeleteAccountButton(),
      ],
    );
  }
}

/// How many notices the person has not read yet. Where that is not known it does
/// not say that there is nothing new.
class _Notices extends ConsumerWidget {
  const _Notices(this.owner, {required this.path});
  final String owner;
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final notices = ref.watch(noticesProvider(owner));
    return HaqLinkRow(
      icon: HaqIcons.bell,
      label: text.noticesTitle,
      detail: notices.when(
        skipLoadingOnRefresh: !notices.hasError,
        loading: () => text.loading,
        error: (_, _) => text.notLoaded,
        data: (_) => text.noticesNew(newNotices(ref, owner)),
      ),
      onTap: () => context.push(path),
    );
  }
}

/// How many requests the person sent and how many cases are shared with
/// them, as History lists them.
class _Activity extends ConsumerWidget {
  const _Activity(this.owner);
  final String owner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final history = ref.watch(citizenHistoryProvider(owner));
    return HaqLinkRow(
      icon: HaqIcons.clock,
      label: text.activityTitle,
      detail: history.when(
        skipLoadingOnRefresh: !history.hasError,
        loading: () => text.loading,
        error: (_, _) => text.notLoaded,
        data: (history) => text.activityCounts(
          history.requests.length,
          history.cases.where((item) => !item.withdrawn).length,
        ),
      ),
      onTap: () => unawaited(LeaveScope.openTab(context, citizenHistoryPath)),
    );
  }
}

/// Leads to the lawyer application of a citizen, and to its form while there
/// is none.
class _LawyerApplication extends ConsumerWidget {
  const _LawyerApplication();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final status = switch (ref.watch(accountResolutionProvider)) {
      AccountReady(:final account) => account.lawyerStatus,
      _ => null,
    };
    return HaqLinkRow(
      icon: HaqIcons.card,
      label: text.lawyerApplicationTitle,
      detail: switch (status) {
        LawyerApplicationStatus.pending => text.applicationPending,
        LawyerApplicationStatus.rejected => text.applicationRejected,
        _ => text.applicationNone,
      },
      onTap: () => context.push(lawyerApplicationStatusPath),
    );
  }
}

/// The three dots at the end of the bar, which open the settings. For a lawyer
/// with the number of new notices.
class SettingsButton extends ConsumerWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lawyer = ref.watch(lawyerOwnerProvider);
    final p = HaqPalette.of(context);
    final dots = Icon(
      HaqIcons.dots,
      size: 24,
      color: OnField.of(context)?.ink(p) ?? p.mute,
    );
    return IconButton(
      tooltip: AppLocalizations.of(context).settingsTitle,
      icon: lawyer == null ? dots : NoticesBadge(owner: lawyer, child: dots),
      onPressed: () => context.push(settingsPath),
    );
  }
}
