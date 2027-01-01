import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n_context.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/haq_widgets.dart';
import 'session_providers.dart';

class ConsentScreen extends ConsumerWidget {
  const ConsentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final required = ref
        .watch(sessionProvider)
        .value
        ?.status
        ?.requiredConsentVersion;
    // Never record acceptance of wording this build cannot display.
    final outdated = required != null && required != AppConfig.consentVersion;
    return HaqScaffold(
      title: l.consentTitle,
      actions: const [Pill('2 / 2', round: true)],
      subHeader: const ProgressLine(1),
      bottom: outdated
          ? InfoNote(l.updateForConsent, warning: true)
          : Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                ActionButton(
                  l.consentAccept,
                  icon: LucideIcons.check,
                  onPressed: required == null
                      ? null
                      : () async {
                          await ref
                              .read(authRepositoryProvider)
                              .acceptConsent(required);
                          ref.invalidate(sessionProvider);
                          await ref.read(sessionProvider.future);
                        },
                ),
                ActionButton(
                  l.consentDecline,
                  tone: ActionTone.outline,
                  onPressed: ref.read(sessionActionsProvider).signOut,
                ),
              ],
            ),
      children: [
        for (final (index, (icon, title, body)) in [
          (LucideIcons.bookOpenText, l.consent1Title, l.consent1),
          (LucideIcons.shieldCheck, l.consent2Title, l.consent2),
          (LucideIcons.mapPin, l.consent3Title, l.consent3),
          (LucideIcons.phone, l.consent4Title, l.consent4),
          (LucideIcons.folderOpen, l.consent5Title, l.consent5),
          (LucideIcons.history, l.consent6Title, l.consent6),
        ].indexed)
          DecoratedBox(
            decoration: BoxDecoration(
              border: index == 0
                  ? null
                  : Border(top: BorderSide(color: context.haq.line)),
            ),
            child: Padding(
              padding: EdgeInsets.only(top: index == 0 ? 4 : 16, bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(icon, color: context.haq.accent, size: 22),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(title, style: context.text.titleMedium),
                        Text(body, style: context.text.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        TextButton(
          onPressed: () => context.push('/privacy'),
          child: Text(l.readPolicy),
        ),
        TextButton(
          onPressed: () => context.push('/delete-account'),
          child: Text(l.deleteAccount),
        ),
      ],
    );
  }
}
