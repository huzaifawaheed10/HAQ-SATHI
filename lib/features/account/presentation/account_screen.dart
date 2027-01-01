import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/connectivity/connectivity_status.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/public_help_links.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../../app/router/route_access.dart';
import '../domain/account_status.dart';
import 'account_resolution_controller.dart';
import 'delete_account.dart';
import 'suspension_reason.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(accountResolutionProvider);
    final auth = ref.watch(authenticationControllerProvider);
    String message;
    if (state is AccountLoading) {
      message = text.checkingAccount;
    } else if (state is AccountResolutionError) {
      message = ref.watch(onlineStatusProvider).value == false
          ? text.offlineNotice
          : text.accountError;
    } else if (state is AccountReady && !state.account.isActive) {
      message = text.accountInactive;
    } else if (state is AccountReady &&
        state.account.lawyerStatus == LawyerApplicationStatus.suspended &&
        state.account.role == AccountRole.lawyer) {
      message = text.lawyerSuspended;
    } else if (state is AccountReady &&
        state.account.role == AccountRole.lawyer &&
        state.account.lawyerStatus != LawyerApplicationStatus.verified) {
      message = text.accountRestricted;
    } else if (state is AccountReady) {
      message = text.accountReady;
    } else {
      message = text.signInDescription;
    }
    return EntryPage(
      title: text.appTitle,
      wordmark: true,
      languagePill: true,
      gap: 14,
      children: [
        if (state is AccountLoading) ...[
          const Center(child: CircularProgressIndicator()),
        ],
        HaqSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message, style: Theme.of(context).textTheme.titleMedium),
              if (message == text.lawyerSuspended) const SuspensionReason(),
              if (state is AccountReady &&
                  !state.account.isActive &&
                  state.account.role == AccountRole.citizen)
                const CitizenSuspensionReason(),
            ],
          ),
        ),
        const PublicHelpLinks(),
        if (adminReviewOwner(state, auth) != null) ...[
          OutlinedButton(
            onPressed: () => context.push(adminReviewPath),
            child: Text(text.adminReviewTitle),
          ),
          OutlinedButton(
            onPressed: () => context.push(adminOverviewPath),
            child: Text(
              Localizations.localeOf(context).languageCode == 'ur'
                  ? 'ایڈمن اوورویو'
                  : 'Admin Overview',
            ),
          ),
        ],
        if (lawyerProfileOwner(state, auth) != null) ...[
          OutlinedButton(
            onPressed: () => context.push(lawyerProfilePath),
            child: Text(text.myProfile),
          ),
        ],
        if (citizenProfileOwner(state, auth) != null) ...[
          OutlinedButton(
            onPressed: () => context.push(lawyerDirectoryPath),
            child: Text(text.directoryTitle),
          ),
          OutlinedButton(
            onPressed: () => context.push(citizenProfilePath),
            child: Text(text.myProfile),
          ),
          OutlinedButton(
            onPressed: () => context.push(lawyerApplicationPath),
            child: Text(text.lawyerApplicationTitle),
          ),
        ],
        if (state is AccountResolutionError || state is AccountReady)
          FilledButton(
            onPressed: () =>
                ref.read(accountResolutionProvider.notifier).retry(),
            child: Text(text.retry),
          ),
        OutlinedButton(
          onPressed: () =>
              ref.read(authenticationControllerProvider.notifier).signOut(),
          child: Text(text.signOut),
        ),
        const DeleteAccountButton(),
      ],
    );
  }
}
