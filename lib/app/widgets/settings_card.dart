import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/account/presentation/delete_account.dart';
import '../../features/auth/presentation/authentication_controller.dart';
import '../../l10n/generated/app_localizations.dart';
import '../locale/app_locale_controller.dart';
import '../router/route_access.dart';
import '../theme/app_text_size_controller.dart';
import '../theme/app_theme_mode_controller.dart';
import 'entry_page.dart';
import 'leave_scope.dart';
import 'privacy_policy_link.dart';

/// Language, text size, dark mode and Sign out, the same for everyone.
class SettingsCard extends ConsumerWidget {
  const SettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    final dark = Theme.of(context).brightness == Brightness.dark;
    final largeText = ref.watch(appLargeTextProvider);
    final text = AppLocalizations.of(context);
    return EntryCard(
      // The switch and the chips draw their ripple on it.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text.settingsTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(text.settingsLanguage),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('English'),
                  selected: !urdu,
                  onSelected: (_) =>
                      ref.read(appLocaleProvider.notifier).select('en'),
                ),
                ChoiceChip(
                  label: const Text('اردو'),
                  selected: urdu,
                  onSelected: (_) =>
                      ref.read(appLocaleProvider.notifier).select('ur'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(text.settingsTextSize),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(text.settingsTextNormal),
                  selected: !largeText,
                  onSelected: (_) =>
                      ref.read(appLargeTextProvider.notifier).select(false),
                ),
                ChoiceChip(
                  label: Text(text.settingsTextLarge),
                  selected: largeText,
                  onSelected: (_) =>
                      ref.read(appLargeTextProvider.notifier).select(true),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(text.settingsDarkMode),
              value: dark,
              onChanged: ref.read(appThemeModeProvider.notifier).selectDark,
            ),
            const PrivacyPolicyLink(),
            const TermsLink(),
            TextButton(
              onPressed: () => context.push(blockedPeoplePath),
              child: Text(text.blockedPeople),
            ),
            TextButton(
              onPressed: () async {
                if (!await LeaveScope.confirm(context, signingOut: true)) {
                  return;
                }
                if (!context.mounted) return;
                final account = ref.read(
                  authenticationControllerProvider.notifier,
                );
                // Opened over a page, it closes first.
                if (ModalRoute.of(context) is PopupRoute) {
                  Navigator.pop(context);
                }
                await account.signOut();
              },
              child: Text(text.signOut),
            ),
            const DeleteAccountButton(),
          ],
        ),
      ),
    );
  }
}
