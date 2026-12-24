import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_page.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../../auth/domain/oauth_attempt.dart';
import '../../../app/router/route_access.dart';
import '../domain/account_status.dart';
import 'account_resolution_controller.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  String? freshChoiceUser;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(accountResolutionProvider);
    final auth = ref.watch(authenticationControllerProvider);
    final attempt = auth is AuthenticationAuthenticated ? auth.attempt : null;
    final confirmChoice =
        state is AccountReady &&
        state.account.isActive &&
        hasReviewedCurrentConsent(state.account) &&
        !(state.account.role == AccountRole.lawyer &&
            state.account.lawyerStatus != LawyerApplicationStatus.verified) &&
        attempt != null &&
        (attempt.intent != null || attempt.uncertain) &&
        attempt.userId == state.userId &&
        attempt.validAt(DateTime.now());
    final canChooseFresh =
        state is AccountReady &&
        auth is AuthenticationAuthenticated &&
        auth.identity.userId == state.userId &&
        state.account.isActive &&
        hasReviewedCurrentConsent(state.account) &&
        !(state.account.role == AccountRole.lawyer &&
            state.account.lawyerStatus != LawyerApplicationStatus.verified) &&
        !confirmChoice;
    String message;
    if (state is AccountLoading) {
      message = text.checkingAccount;
    } else if (state is AccountResolutionError) {
      message = text.accountError;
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
      children: [
        if (confirmChoice) ...[
          _RegistrationConfirmation(
            key: ValueKey(
              '${attempt.startedAt.toIso8601String()}-${state.userId}',
            ),
            account: state.account,
            attempt: attempt,
          ),
          const SizedBox(height: 16),
        ],
        if (canChooseFresh && freshChoiceUser == state.userId) ...[
          _RegistrationConfirmation(
            key: ValueKey('fresh-${state.userId}'),
            account: state.account,
            attempt: OAuthAttempt(
              startedAt: DateTime.now().toUtc(),
              provider: 'unknown',
              uncertain: true,
              userId: state.userId,
            ),
            onDone: () => setState(() => freshChoiceUser = null),
          ),
          const SizedBox(height: 16),
        ] else if (canChooseFresh) ...[
          OutlinedButton(
            onPressed: () => setState(() => freshChoiceUser = state.userId),
            child: Text(text.chooseRegistrationAgain),
          ),
          const SizedBox(height: 16),
        ],
        if (state is AccountLoading) ...[
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 16),
        ],
        EntryCard(
          child: Text(message, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: 16),
        if (adminReviewOwner(state, auth) != null) ...[
          FilledButton(
            onPressed: () => context.push(adminReviewPath),
            child: Text(text.adminReviewTitle),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => context.push(adminOverviewPath),
            child: Text(
              Localizations.localeOf(context).languageCode == 'ur'
                  ? 'ایڈمن اوورویو'
                  : 'Admin Overview',
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (lawyerProfileOwner(state, auth) != null) ...[
          FilledButton(
            onPressed: () => context.push(lawyerProfilePath),
            child: Text(text.myProfile),
          ),
          const SizedBox(height: 8),
        ],
        if (state is AccountReady &&
            freshChoiceUser != state.userId &&
            citizenProfileOwner(state, auth) != null) ...[
          FilledButton(
            onPressed: () => context.push(lawyerDirectoryPath),
            child: Text(text.directoryTitle),
          ),
          FilledButton(
            onPressed: () => context.push(citizenProfilePath),
            child: Text(text.myProfile),
          ),
          OutlinedButton(
            onPressed: () => context.push(lawyerApplicationPath),
            child: Text(text.lawyerApplicationTitle),
          ),
          const SizedBox(height: 8),
        ],
        if (state is AccountResolutionError || state is AccountReady)
          OutlinedButton(
            onPressed: () =>
                ref.read(accountResolutionProvider.notifier).retry(),
            child: Text(text.retry),
          ),
        TextButton(
          onPressed: () =>
              ref.read(authenticationControllerProvider.notifier).signOut(),
          child: Text(text.signOut),
        ),
      ],
    );
  }
}

class _RegistrationConfirmation extends ConsumerStatefulWidget {
  const _RegistrationConfirmation({
    super.key,
    required this.account,
    required this.attempt,
    this.onDone,
  });
  final AccountStatus account;
  final OAuthAttempt attempt;
  final VoidCallback? onDone;

  @override
  ConsumerState<_RegistrationConfirmation> createState() =>
      _RegistrationConfirmationState();
}

class _RegistrationConfirmationState
    extends ConsumerState<_RegistrationConfirmation> {
  RegistrationIntent? selected;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final choice = widget.attempt.intent ?? selected;
    final account = widget.account;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          text.confirmRegistration,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        EntryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.attempt.intent == null) ...[
                Text(
                  widget.onDone == null
                      ? text.chooseAgain
                      : text.chooseRegistration,
                ),
                for (final item in RegistrationIntent.values)
                  Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      title: Text(
                        item == RegistrationIntent.citizen
                            ? text.citizenChoice
                            : text.lawyerChoice,
                      ),
                      selected: selected == item,
                      leading: Icon(
                        selected == item
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                      ),
                      onTap: () => setState(() => selected = item),
                    ),
                  ),
              ] else
                Text(
                  choice == RegistrationIntent.citizen
                      ? text.confirmCitizen
                      : text.confirmLawyer,
                ),
              const SizedBox(height: 12),
              Text(text.registrationAuthority),
              const SizedBox(height: 12),
              Text(switch (account.role) {
                AccountRole.citizen => text.serverCitizen,
                AccountRole.lawyer => text.serverLawyer,
                AccountRole.admin => text.serverAdmin,
              }),
              if (account.lawyerStatus == LawyerApplicationStatus.pending)
                Text(text.applicationPending),
              if (account.lawyerStatus == LawyerApplicationStatus.rejected)
                Text(text.applicationRejected),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: choice == null ? null : () => _finish(confirmed: true),
          child: Text(text.confirmChoice),
        ),
        TextButton(
          onPressed: () => _finish(confirmed: false),
          child: Text(text.discardChoice),
        ),
      ],
    );
  }

  Future<void> _finish({required bool confirmed}) async {
    if (widget.onDone case final onDone?) {
      onDone();
      return;
    }
    final lawyer =
        confirmed &&
        (widget.attempt.intent ?? selected) == RegistrationIntent.lawyer;
    await ref
        .read(authenticationControllerProvider.notifier)
        .clearRegistrationIntent();
    if (!mounted) return;
    final auth = ref.read(authenticationControllerProvider);
    if (auth is! AuthenticationAuthenticated) return;
    // The choice is used up, so leave the holding page. A confirmed lawyer
    // interest continues to the application form when this account may apply;
    // anything else opens the home screen the router picks for the account.
    final canApply =
        citizenProfileOwner(ref.read(accountResolutionProvider), auth) != null;
    context.go(lawyer && canApply ? lawyerApplicationPath : '/');
  }
}
