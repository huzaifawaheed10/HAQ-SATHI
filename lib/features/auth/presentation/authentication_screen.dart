import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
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
  bool registration = false;
  RegistrationIntent? choice;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    ref.listen(authenticationControllerProvider, (previous, next) {
      if (choice != null &&
          (next is AuthenticationProviderAbandoned ||
              next is AuthenticationRecoverableFailure)) {
        setState(() => choice = null);
      }
    });
    final auth = ref.watch(authenticationControllerProvider);
    final controller = ref.read(authenticationControllerProvider.notifier);
    final busy =
        auth is AuthenticationInProgress ||
        auth is AuthenticationInitializing ||
        auth is AuthenticationAuthenticated;
    final waiting = auth is AuthenticationAwaitingProvider;
    final abandoned = auth is AuthenticationProviderAbandoned;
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
        const SizedBox(height: 24),
        if (busy) ...[
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 12),
          Text(
            auth is AuthenticationAuthenticated
                ? text.checkingAccount
                : text.openingProvider,
          ),
        ] else if (waiting) ...[
          Text(text.waitingProvider),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              setState(() => choice = null);
              controller.dismissProviderWait();
            },
            child: Text(text.returnToSignIn),
          ),
        ] else if (abandoned) ...[
          EntryCard(child: Text(text.abandonedProvider)),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: controller.acknowledgeBrowserClosed,
            child: Text(text.browserClosed),
          ),
        ] else ...[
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
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(text.signInMode),
                selected: !registration,
                onSelected: (_) => setState(() {
                  registration = false;
                  choice = null;
                }),
              ),
              ChoiceChip(
                label: Text(text.registrationMode),
                selected: registration,
                onSelected: (_) => setState(() {
                  registration = true;
                  choice = null;
                }),
              ),
            ],
          ),
          if (registration) ...[
            const SizedBox(height: 16),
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
                      selected: choice == item,
                      child: Material(
                        color: choice == item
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
                                  color: choice == item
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
                                    color: choice == item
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
            if (choice != null) ...[
              const SizedBox(height: 8),
              Text(
                choice == RegistrationIntent.citizen
                    ? text.citizenChoiceHelp
                    : text.lawyerChoiceHelp,
              ),
            ],
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: registration && choice == null
                ? null
                : () => controller.signIn(
                    AuthenticationProvider.google,
                    intent: registration ? choice : null,
                  ),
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
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: registration && choice == null
                ? null
                : () => controller.signIn(
                    AuthenticationProvider.facebook,
                    intent: registration ? choice : null,
                  ),
            icon: const CircleAvatar(
              radius: 10,
              backgroundColor: Color(0xFF1877F2),
              child: Text(
                'f',
                style: TextStyle(color: Colors.white, fontSize: 12, height: 1),
              ),
            ),
            label: Text(text.signInFacebook),
          ),
        ],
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
