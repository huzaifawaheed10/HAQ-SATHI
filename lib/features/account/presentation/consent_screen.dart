import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/settings/location_choice.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../domain/account_status.dart';
import 'account_resolution_controller.dart';
import 'consent_controller.dart';
import 'consent_text_screen.dart';
import 'delete_account.dart';
import 'suspension_reason.dart';

/// The second and last step of joining. The button accepts the full privacy
/// text and the terms of use, which open from the links above it.
class ConsentScreen extends ConsumerWidget {
  const ConsentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    void openPrivacy() => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ConsentTextScreen()));
    void openTerms() => context.push(termsPath);
    return EntryPage(
      title: text.consentTitle,
      chip: HaqChip(text.consentStep),
      action: HaqMenu([
        HaqMenuItem(
          Icons.chat_bubble_outline,
          text.askRights,
          () => context.push(citizenRightsPath),
        ),
        HaqMenuItem(
          Icons.warning_amber_outlined,
          text.emergencyGuide,
          () => context.push(citizenEmergencyPath),
        ),
        HaqMenuItem(
          Icons.logout,
          text.signOut,
          () => ref.read(authenticationControllerProvider.notifier).signOut(),
        ),
        HaqMenuItem(
          Icons.delete_outline,
          text.deleteAccount,
          () => deleteMyAccount(context, ref),
          danger: true,
        ),
      ]),
      under: const _Progress(),
      gap: 10,
      children: [
        if (account is AccountReady &&
            account.account.role == AccountRole.lawyer &&
            account.account.lawyerStatus == LawyerApplicationStatus.suspended)
          EntryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(text.lawyerSuspended), const SuspensionReason()],
            ),
          ),
        if (!versionKnown) ...[
          Text(text.consentUnavailable),
          OutlinedButton(
            onPressed: () =>
                ref.read(accountResolutionProvider.notifier).retry(),
            child: Text(text.retry),
          ),
        ] else ...[
          _Point(
            icon: Icons.article_outlined,
            title: text.consentInfoTitle,
            body: text.consentInfoBody,
          ),
          _Point(
            icon: Icons.verified_user_outlined,
            gold: true,
            title: text.consentLawyersTitle,
            body: text.consentLawyersBody,
          ),
          EntryCard(
            child: HaqSwitchRow(
              leading: const HaqIconBox(Icons.location_on_outlined),
              label: text.consentLocationTitle,
              detail: text.consentLocationBody,
              value: ref.watch(useLocationProvider),
              onChanged: ref.read(useLocationProvider.notifier).select,
            ),
          ),
          if (action == ConsentAction.failure)
            Text(
              text.consentFailure,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (submitting) Text(text.consentSaving),
          // Neither is missing for the moment before this page closes.
          if (needsPrivacy || needsTerms)
            LinkedText(
              needsPrivacy && needsTerms
                  ? text.consentReadBoth
                  : needsPrivacy
                  ? text.consentReadPrivacy
                  : text.consentReadTerms,
              onTap: [if (needsPrivacy) openPrivacy, if (needsTerms) openTerms],
            ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: submitting
                ? null
                : ref.read(consentControllerProvider.notifier).accept,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: HaqMainLabel(text.consentEnter),
          ),
        ],
      ],
    );
  }
}

/// The bar under the title: both steps are reached.
class _Progress extends StatelessWidget {
  const _Progress();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: Padding(
      padding: EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HaqPalette.accent,
          borderRadius: BorderRadius.all(Radius.circular(999)),
        ),
        child: SizedBox(height: 6, width: double.infinity),
      ),
    ),
  );
}

class _Point extends StatelessWidget {
  const _Point({
    required this.icon,
    required this.title,
    required this.body,
    this.gold = false,
  });
  final IconData icon;
  final String title;
  final String body;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    return EntryCard(
      child: Row(
        children: [
          HaqIconBox(icon, gold: gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: texts.titleSmall),
                Text(
                  body,
                  style: texts.bodySmall!.copyWith(
                    color: HaqPalette.of(context).mute,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const CircleAvatar(
            radius: 10,
            backgroundColor: HaqPalette.accent,
            child: Icon(Icons.check, size: 13, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
