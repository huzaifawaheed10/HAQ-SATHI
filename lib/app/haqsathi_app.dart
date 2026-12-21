import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'locale/app_locale_controller.dart';
import 'router/app_router.dart';
import 'theme/app_theme_mode_controller.dart';
import 'theme/app_text_size_controller.dart';

class HaqSathiApp extends ConsumerWidget {
  const HaqSathiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(appThemeModeProvider),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        if (!ref.watch(appLargeTextProvider)) return child ?? const SizedBox();
        return MediaQuery(
          data: media.copyWith(textScaler: _LargeTextScaler(media.textScaler)),
          child: child ?? const SizedBox(),
        );
      },
      locale: ref.watch(appLocaleProvider),
      routerConfig: ref.watch(appRouterProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}

class _LargeTextScaler extends TextScaler {
  const _LargeTextScaler(this.base);
  final TextScaler base;

  @override
  double scale(double fontSize) => base.scale(fontSize) * 1.2;

  @override
  double get textScaleFactor => base.scale(1) * 1.2;
}
