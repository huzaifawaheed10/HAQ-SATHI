import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_bootstrap.dart';

/// A safe fallback when the development configuration or SDK cannot initialize.
class BootstrapErrorApp extends StatelessWidget {
  const BootstrapErrorApp({required this.failure, super.key});

  final BootstrapFailure failure;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          final text = AppLocalizations.of(context);
          final message = switch (failure) {
            BootstrapFailure.missingConfig => text.bootstrapMissingConfig,
            BootstrapFailure.project => text.bootstrapWrongProject,
            BootstrapFailure.publishableKey => text.bootstrapWrongKey,
            BootstrapFailure.initialization => text.bootstrapInitFailed,
            BootstrapFailure.unsupportedBuild => text.bootstrapUnsupportedBuild,
          };
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(message, textAlign: TextAlign.center),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
