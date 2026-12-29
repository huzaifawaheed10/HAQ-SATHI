import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/connectivity/connectivity_status.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/authentication_repository.dart';
import '../domain/oauth_attempt.dart';
import 'authentication_controller.dart';
import 'authentication_failure_message.dart';
import 'authentication_state.dart';

/// How somebody joins. The card only says what to open after the sign-in: the
/// role comes from the server, so the Admin card makes nobody an administrator.
enum _RoleCard {
  citizen(Icons.person_outline, RegistrationIntent.citizen),
  lawyer(Icons.business_center_outlined, RegistrationIntent.lawyer),
  admin(Icons.verified_user_outlined, null);

  const _RoleCard(this.icon, this.intent);
  final IconData icon;
  final RegistrationIntent? intent;
}

class AuthenticationScreen extends ConsumerStatefulWidget {
  const AuthenticationScreen({super.key});

  @override
  ConsumerState<AuthenticationScreen> createState() =>
      _AuthenticationScreenState();
}

class _AuthenticationScreenState extends ConsumerState<AuthenticationScreen> {
  _RoleCard? _choice;
  bool _offline = false;

  /// Says that there is no internet before a browser opens that could only
  /// show an error.
  Future<void> _google(RegistrationIntent? intent) async {
    setState(() => _offline = false);
    var online = true;
    try {
      online = await ref.read(connectivityRepositoryProvider).isOnline();
    } catch (_) {
      // Not knowing is no reason to stop.
    }
    if (!mounted) return;
    if (!online) {
      setState(() => _offline = true);
      return;
    }
    await ref
        .read(authenticationControllerProvider.notifier)
        .signIn(AuthenticationProvider.google, intent: intent);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final auth = ref.watch(authenticationControllerProvider);
    final busy =
        auth is AuthenticationInProgress ||
        auth is AuthenticationInitializing ||
        auth is AuthenticationAuthenticated;
    // The card of the last try, also after a restart of the app.
    final selected =
        _choice ??
        switch (auth) {
          AuthenticationAwaitingProvider(intent: RegistrationIntent.lawyer) =>
            _RoleCard.lawyer,
          _ => _RoleCard.citizen,
        };
    final failure = _offline
        ? text.authNetworkFailure
        : auth is AuthenticationRecoverableFailure
        ? authenticationFailureMessage(auth.failure, text)
        : null;
    return EntryPage(
      title: text.appTitle,
      wordmark: true,
      logo: true,
      languagePill: true,
      gap: 10,
      children: [
        if (busy) ...[
          const Center(child: CircularProgressIndicator()),
          Text(
            auth is AuthenticationAuthenticated
                ? text.checkingAccount
                : text.openingProvider,
            textAlign: TextAlign.center,
          ),
        ] else ...[
          HaqRow([
            for (final card in _RoleCard.values)
              _RoleCardButton(
                card: card,
                label: switch (card) {
                  _RoleCard.citizen => text.citizenChoice,
                  _RoleCard.lawyer => text.lawyerChoice,
                  _RoleCard.admin => text.adminChoice,
                },
                selected: card == selected,
                onTap: () => setState(() => _choice = card),
              ),
          ]),
          if (failure != null)
            Text(
              failure,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (auth is AuthenticationRecoverableFailure && !_offline)
            OutlinedButton(
              onPressed: ref
                  .read(authenticationControllerProvider.notifier)
                  .retryRestoration,
              child: Text(text.retry),
            ),
          FilledButton.icon(
            onPressed: () => _google(selected.intent),
            icon: const CircleAvatar(
              radius: 9,
              backgroundColor: Color(0xFFEA4335),
              child: Text(
                'G',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Inter',
                  fontSize: 11,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            label: Text(text.signInGoogle),
          ),
        ],
        EntryCard(
          title: text.whyTitle,
          child: Column(
            children: [
              // Both work without an account.
              _WhyLink(text.whyRights, citizenRightsPath),
              _WhyLink(text.whyEmergency, citizenEmergencyPath),
              const SizedBox(height: 4),
              HaqCheckLine(text.whyLawyers),
            ],
          ),
        ),
        HaqNote(text.phoneAfterAccept),
        if (!busy)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: LinkedText(
              text.alreadySignIn,
              textAlign: TextAlign.center,
              onTap: [() => _google(null)],
            ),
          ),
        LinkedText(
          text.agreeByContinuing,
          textAlign: TextAlign.center,
          onTap: [
            () => context.push(termsPath),
            () => context.push(privacyPolicyPath),
          ],
        ),
      ],
    );
  }
}

class _RoleCardButton extends StatelessWidget {
  const _RoleCardButton({
    required this.card,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final _RoleCard card;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? HaqPalette.accent : p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? HaqPalette.accent : p.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: Column(
              children: [
                HaqIconBox(
                  card.icon,
                  size: 32,
                  gold: card == _RoleCard.admin,
                  onGreen: selected,
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium!.copyWith(
                    color: selected ? Colors.white : p.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A reason that can be tried at once.
class _WhyLink extends StatelessWidget {
  const _WhyLink(this.label, this.path);
  final String label;
  final String path;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push(path),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(child: HaqCheckLine(label)),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: HaqPalette.of(context).mute,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
