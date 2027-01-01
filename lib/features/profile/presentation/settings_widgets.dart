import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n_context.dart';
import '../../../core/platform/device_services.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../auth/domain/session.dart';
import '../../auth/presentation/account_state_screens.dart';
import '../../auth/presentation/session_providers.dart';

class DisplaySettingsCard extends ConsumerWidget {
  const DisplaySettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    return HaqCard.column(
      title: l.settings,
      children: [
        FieldLabel(l.language),
        ChoiceChips(
          options: const {'en': 'English', 'ur': 'اردو'},
          selected: {context.isUrdu ? 'ur' : 'en'},
          onSelected: controller.setLocale,
        ),
        FieldLabel(l.textSize),
        ChoiceChips(
          options: {false: l.normal, true: l.large},
          selected: {settings.largeText},
          onSelected: controller.setLargeText,
        ),
        SwitchRow(
          label: l.darkMode,
          value: Theme.of(context).brightness == Brightness.dark,
          onChanged: controller.setDarkMode,
        ),
      ],
    );
  }
}

class AccountActionsCard extends ConsumerWidget {
  const AccountActionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final session = ref.watch(sessionProvider).value;
    return HaqCard.column(
      title: l.account,
      children: [
        for (final (icon, label, route) in [
          (LucideIcons.shieldAlert, l.privacyPolicy, '/privacy'),
          if (session != null) ...[
            (LucideIcons.share2, l.sharingControls, '/sharing'),
            if (session.status?.role != AccountRole.admin)
              (LucideIcons.userX, l.deleteAccount, '/delete-account'),
          ],
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon),
            title: Text(label),
            onTap: () => context.push(route),
          ),
        if (AppConfig.supportEmail.isNotEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.mail),
            title: Text(l.contactSupport),
            subtitle: const Text(AppConfig.supportEmail),
            onTap: () =>
                ref.read(externalAppsProvider).email(AppConfig.supportEmail),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(LucideIcons.fileText),
          title: Text(l.licences),
          onTap: () =>
              showLicensePage(context: context, applicationName: l.appTitle),
        ),
        if (session != null) const SignOutButton(),
      ],
    );
  }
}
