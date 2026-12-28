import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/privacy_policy_link.dart';
import '../../../app/widgets/public_help_links.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import 'suspension_reason.dart';
import '../domain/account_status.dart';
import 'account_resolution_controller.dart';
import 'consent_controller.dart';
import 'delete_account.dart';
import 'development_consent.dart';
import '../../legal/presentation/legal_text.dart';

class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({super.key});

  @override
  ConsumerState<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends ConsumerState<ConsentScreen> {
  bool _declined = false;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final account = ref.watch(accountResolutionProvider);
    final action = ref.watch(consentControllerProvider);
    final versionKnown =
        account is AccountReady &&
        account.account.requiredConsentVersion ==
            reviewedDevelopmentConsentVersion;
    final submitting = action == ConsentAction.submitting;
    // Who accepted the privacy text before is asked for the terms alone.
    final needsPrivacy =
        account is! AccountReady || !account.account.hasCurrentConsent;
    final needsTerms =
        account is AccountReady && !account.account.hasAcceptedTerms;
    final title = needsPrivacy ? text.consentTitle : text.termsTitle;
    return EntryPage(
      title: title,
      brandedAppBar: true,
      header: EntryScreenHeader.neutral(title: title, pill: null),
      children: [
        if (account is AccountReady &&
            account.account.role == AccountRole.lawyer &&
            account.account.lawyerStatus ==
                LawyerApplicationStatus.suspended) ...[
          Text(text.lawyerSuspended),
          const SuspensionReason(),
          const SizedBox(height: 16),
        ],
        if (!versionKnown) ...[
          Text(text.consentUnavailable),
          OutlinedButton(
            onPressed: () =>
                ref.read(accountResolutionProvider.notifier).retry(),
            child: Text(text.retry),
          ),
        ] else if (_declined) ...[
          Text(text.consentDeclined),
          OutlinedButton(
            onPressed: () => setState(() => _declined = false),
            child: Text(text.consentReview),
          ),
          const SizedBox(height: 16),
          const PublicHelpLinks(),
        ] else ...[
          if (needsPrivacy) ...[
            Text(text.consentEnglishNotice),
            const SizedBox(height: 16),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Privacy & Safety — HaqSathi',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  for (final paragraph in developmentConsentParagraphs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: EntryCard(child: Text(paragraph)),
                    ),
                ],
              ),
            ),
          ],
          if (needsTerms) ...[
            if (needsPrivacy) ...[
              Text(text.consentAlsoTerms),
              const SizedBox(height: 12),
            ],
            Text(text.termsDraft),
            const SizedBox(height: 12),
            const LegalText(termsAsset),
          ],
          if (action == ConsentAction.failure)
            Text(
              text.consentFailure,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (submitting) Text(text.consentSaving),
          FilledButton(
            onPressed: submitting
                ? null
                : () => ref.read(consentControllerProvider.notifier).accept(),
            child: Text(needsPrivacy ? text.consentAccept : text.termsAccept),
          ),
          OutlinedButton(
            onPressed: submitting
                ? null
                : () => setState(() => _declined = true),
            child: Text(text.consentDecline),
          ),
        ],
        const PrivacyPolicyLink(),
        TextButton(
          onPressed: () =>
              ref.read(authenticationControllerProvider.notifier).signOut(),
          child: Text(text.signOut),
        ),
        const DeleteAccountButton(),
      ],
    );
  }
}
