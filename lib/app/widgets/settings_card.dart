import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../locale/app_locale_controller.dart';
import '../theme/app_text_size_controller.dart';
import '../theme/app_theme_mode_controller.dart';
import 'haq_parts.dart';

/// Language, text size and dark mode, the same for everyone.
class SettingsCard extends ConsumerWidget {
  const SettingsCard({super.key, this.more});

  /// A last row, which leads to everything else.
  final Widget? more;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    final large = ref.watch(appLargeTextProvider);
    final language = ref.read(appLocaleProvider.notifier);
    final size = ref.read(appLargeTextProvider.notifier);
    return HaqSection(
      title: text.settingsTitle,
      gap: 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 5,
        children: [
          _Choices(text.settingsLanguage, [
            ('English', !urdu, () => language.select('en')),
            ('اردو', urdu, () => language.select('ur')),
          ]),
          _Choices(text.settingsTextSize, [
            (text.settingsTextNormal, !large, () => size.select(false)),
            (text.settingsTextLarge, large, () => size.select(true)),
          ]),
          HaqSwitchRow(
            label: text.settingsDarkMode,
            value: Theme.of(context).brightness == Brightness.dark,
            onChanged: ref.read(appThemeModeProvider.notifier).selectDark,
          ),
          ?more,
        ],
      ),
    );
  }
}

class _Choices extends StatelessWidget {
  const _Choices(this.label, this.choices);
  final String label;
  final List<(String label, bool chosen, VoidCallback choose)> choices;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    // With large letters the choices stand under their label.
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        ExcludeSemantics(
          child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, chosen, choose) in choices)
              HaqChoice(
                label: label,
                size: KeySize.choice,
                selected: chosen,
                onSelected: (_) => choose(),
              ),
          ],
        ),
      ],
    ),
  );
}
