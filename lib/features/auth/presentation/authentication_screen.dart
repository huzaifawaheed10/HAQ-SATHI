import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/connectivity/connectivity_status.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/not_government_notice.dart';
import '../../../app/widgets/privacy_policy_link.dart';
import '../../../app/widgets/public_help_links.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/authentication_repository.dart';
import '../domain/oauth_attempt.dart';
import 'authentication_controller.dart';
import 'authentication_failure_message.dart';
import 'authentication_state.dart';

class AuthenticationScreen extends ConsumerStatefulWidget {
  const AuthenticationScreen({super.key});

  @override
  ConsumerState<AuthenticationScreen> createState() =>
      _AuthenticationScreenState();
}

class _AuthenticationScreenState extends ConsumerState<AuthenticationScreen> {
  /// "Already registered? Sign in" was chosen. The cards come first.
  bool signingIn = false;
  RegistrationIntent? choice;
  bool offline = false;

  /// Says that there is no internet before a browser opens that could only
  /// show an error.
  Future<void> _google(RegistrationIntent? intent) async {
    setState(() => offline = false);
    var online = true;
    try {
      online = await ref.read(connectivityRepositoryProvider).isOnline();
    } catch (_) {
      // Not knowing is no reason to stop.
    }
    if (!mounted) return;
    if (!online) {
      setState(() => offline = true);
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
    final controller = ref.read(authenticationControllerProvider.notifier);
    final busy =
        auth is AuthenticationInProgress ||
        auth is AuthenticationInitializing ||
        auth is AuthenticationAuthenticated;
    // The card of the last try, also after a restart of the app.
    final selected =
        choice ?? (auth is AuthenticationAwaitingProvider ? auth.intent : null);
    return EntryPage(
      title: text.appTitle,
      // The design's sign-up frame (S01) has the wordmark and language pill.
      brandedAppBar: true,
      children: [
        Text(
          text.signInTitle,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        EntryCard(child: Text(text.signInDescription)),
        const SizedBox(height: 8),
        Text(text.accountAge),
        const SizedBox(height: 24),
        if (busy) ...[
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 12),
          Text(
            auth is AuthenticationAuthenticated
                ? text.checkingAccount
                : text.openingProvider,
          ),
        ] else ...[
          if (!signingIn) ...[
            Text(text.chooseRegistration),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final item in RegistrationIntent.values) ...[
                  if (item != RegistrationIntent.values.first)
                    const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected == item,
                      child: Material(
                        color: selected == item
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => setState(() => choice = item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 6,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  item == RegistrationIntent.citizen
                                      ? Icons.person_outline
                                      : Icons.work_outline,
                                  color: selected == item
                                      ? Theme.of(context).colorScheme.onPrimary
                                      : Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item == RegistrationIntent.citizen
                                      ? text.citizenChoice
                                      : text.lawyerChoice,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: selected == item
                                        ? Theme.of(context)
                                              .colorScheme
                                              .onPrimary
                                        : Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (selected != null) ...[
              const SizedBox(height: 8),
              Text(
                selected == RegistrationIntent.citizen
                    ? text.citizenChoiceHelp
                    : text.lawyerChoiceHelp,
              ),
            ],
          ],
          const SizedBox(height: 16),
          if (offline) ...[
            Text(
              text.authNetworkFailure,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
          ],
          if (auth is AuthenticationRecoverableFailure) ...[
            Text(
              authenticationFailureMessage(auth.failure, text),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: controller.retryRestoration,
              child: Text(text.retry),
            ),
          ],
          OutlinedButton.icon(
            onPressed: !signingIn && selected == null
                ? null
                : () => _google(signingIn ? null : selected),
            icon: const CircleAvatar(
              radius: 10,
              backgroundColor: Color(0xFFEA4335),
              child: Text(
                'G',
                style: TextStyle(color: Colors.white, fontSize: 12, height: 1),
              ),
            ),
            label: Text(text.signInGoogle),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() {
              signingIn = !signingIn;
              offline = false;
            }),
            child: Text(signingIn ? text.newHere : text.alreadyRegistered),
          ),
        ],
        const SizedBox(height: 24),
        const PublicHelpLinks(),
        const SizedBox(height: 24),
        const NotGovernmentNotice(),
        const PrivacyPolicyLink(),
        const TermsLink(),
        const SizedBox(height: 24),
        const _WhyHaqSathi(),
      ],
    );
  }
}

/// The design's "Why HaqSathi" list (frame S01), reworded so that each line
/// says only what the app does today. The Urdu is unreviewed.
class _WhyHaqSathi extends StatelessWidget {
  const _WhyHaqSathi();

  @override
  Widget build(BuildContext context) {
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    final theme = Theme.of(context);
    final items = ur
        ? const [
            'آئینی حقوق کے آرٹیکل اردو اور انگریزی میں پڑھیں',
            'پولیس کے روکنے یا گرفتاری پر ہنگامی رہنمائی، اور ہنگامی رابطہ نمبر پر ایس ایم ایس الرٹ',
            'شہر کے لحاظ سے تصدیق شدہ وکلا، بشمول مفت مقدمات قبول کرنے والے وکلا',
          ]
        : const [
            'Read constitutional rights articles in Urdu and English',
            'Emergency guide for police stops and arrests, with an SMS alert to your emergency contact',
            'Verified lawyers by city, including lawyers who accept free cases',
          ];
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ur ? 'حق ساتھی کیوں' : 'Why HaqSathi',
            style: theme.textTheme.titleSmall?.copyWith(
              fontFamily: 'PlusJakartaSans',
              fontFamilyFallback: const ['NotoNastaliqUrdu'],
              fontWeight: FontWeight.w700,
            ),
          ),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: HaqPalette.of(context).green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(item)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
