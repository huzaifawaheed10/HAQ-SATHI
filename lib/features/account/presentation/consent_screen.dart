import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/settings/location_choice.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../domain/account_status.dart';
import 'account_resolution_controller.dart';
import 'consent_controller.dart';
import 'consent_text_screen.dart';
import 'delete_account.dart';
import 'suspension_reason.dart';

/// The second and last step of joining. The button accepts the full privacy
/// text and the terms of use, which open from the links below it.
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
      head: PageHead(
        sheetAt: 262,
        big: text.consentBefore,
        bigSize: 28,
        object: const HeadObject(
          'cat_rights',
          size: 236,
          top: 63.6,
          end: 2,
          air: 28,
        ),
      ),
      first: versionKnown ? 16 : null,
      chip: HaqChip(text.consentStep),
      action: HaqMenu([
        HaqMenuItem(
          HaqIcons.chat,
          text.askRights,
          () => context.push(citizenRightsPath),
        ),
        HaqMenuItem(
          HaqIcons.warning,
          text.emergencyGuide,
          () => context.push(citizenEmergencyPath),
        ),
        HaqMenuItem(
          HaqIcons.leave,
          text.signOut,
          () => ref.read(authenticationControllerProvider.notifier).signOut(),
        ),
        HaqMenuItem(
          HaqIcons.bin,
          text.deleteAccount,
          () => deleteMyAccount(context, ref),
          danger: true,
        ),
      ]),
      last: [
        if (versionKnown) ...[
          FilledButton.icon(
            style: haqKey(context, kind: KeyKind.main, size: KeySize.large),
            onPressed: submitting
                ? null
                : ref.read(consentControllerProvider.notifier).accept,
            icon: const Icon(HaqIcons.check),
            label: Text(text.consentEnter, textAlign: TextAlign.center),
          ),
          // Neither is missing for the moment before this page closes.
          if (needsPrivacy || needsTerms)
            LinkedText(
              needsPrivacy && needsTerms
                  ? text.consentReadBoth
                  : needsPrivacy
                  ? text.consentReadPrivacy
                  : text.consentReadTerms,
              textAlign: TextAlign.center,
              onTap: [if (needsPrivacy) openPrivacy, if (needsTerms) openTerms],
            ),
        ],
      ],
      children: [
        if (account is AccountReady &&
            account.account.role == AccountRole.lawyer &&
            account.account.lawyerStatus == LawyerApplicationStatus.suspended)
          HaqSection(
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
          HaqRows(closed: true, [
            _Point(
              icon: HaqIcons.book,
              title: text.consentInfoTitle,
              body: text.consentInfoBody,
              end: const HaqCoin.check(),
            ),
            _Point(
              icon: HaqIcons.shield,
              title: text.consentLawyersTitle,
              body: text.consentLawyersBody,
              end: const HaqCoin.check(),
            ),
            _LocationPoint(
              value: ref.watch(useLocationProvider),
              onChanged: ref.read(useLocationProvider.notifier).select,
            ),
          ]),
          if (action == ConsentAction.failure)
            Text(
              text.consentFailure,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (submitting) Text(text.consentSaving),
        ],
      ],
    );
  }
}

/// What the app promises, with something at the end of the row.
class _Point extends StatelessWidget {
  const _Point({
    required this.icon,
    required this.title,
    required this.body,
    required this.end,
  });
  final IconData icon;
  final String title;
  final String body;
  final Widget end;

  @override
  Widget build(BuildContext context) {
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          Icon(icon, size: 28, color: p.green),
          const SizedBox(width: 14),
          Expanded(
            child: BesideOrBelow(
              gap: 14,
              below: 8,
              atEnd: true,
              start: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: texts.titleSmall),
                  const SizedBox(height: 2),
                  Text(body, style: texts.bodySmall!.copyWith(color: p.mute)),
                ],
              ),
              end: end,
            ),
          ),
        ],
      ),
    );
  }
}

/// Whether the app may use the place of the phone. The whole row is the switch.
class _LocationPoint extends StatelessWidget {
  const _LocationPoint({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onChanged(!value),
            child: _Point(
              icon: HaqIcons.pin,
              title: text.consentLocationTitle,
              body: text.consentLocationBody,
              end: HaqSwitch(value: value),
            ),
          ),
        ),
      ),
    );
  }
}
