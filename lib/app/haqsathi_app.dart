import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/presentation/authentication_controller.dart';
import '../features/auth/presentation/authentication_state.dart';
import '../features/cases/data/phone_hearing_reminders.dart';
import '../features/cases/presentation/case_reminder.dart';
import '../l10n/generated/app_localizations.dart';
import 'locale/app_locale_controller.dart';
import 'router/app_router.dart';
import '../features/discovery/data/saved_filters.dart';
import '../features/emergency/data/emergency_contact_store.dart';
import '../features/rights/data/question_repository.dart';
import '../features/rights/presentation/question_keeper.dart';
import 'theme/app_theme_mode_controller.dart';
import 'theme/app_text_size_controller.dart';
import 'widgets/entry_header.dart';

class HaqSathiApp extends ConsumerWidget {
  const HaqSathiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The next person on this phone must not get the reminders of this one.
    ref.listen(authenticationControllerProvider, (_, auth) {
      // Nor their emergency contact, their questions and their filters. Only
      // signing out removes them: a start without a session or without
      // internet must keep them.
      if (auth is AuthenticationInProgress &&
          auth.operation == AuthenticationOperation.signOut) {
        for (final forget in [
          ref.read(emergencyContactStoreProvider).clear,
          ref.read(questionRepositoryProvider).forgetOnPhone,
          ref.read(savedFiltersStoreProvider).clear,
        ]) {
          unawaited(forget().catchError((Object _) {}));
        }
      }
      if (auth is AuthenticationUnauthenticated) {
        unawaited(
          setPhoneReminders(
            ref.read(hearingRemindersProvider),
            const [],
            ur: false,
          ),
        );
      }
    });
    ref.watch(questionSyncProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      // It would cover the battery of the phone.
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(appThemeModeProvider),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final page = AnnotatedRegion<SystemUiOverlayStyle>(
          value: phoneButtonBar(context),
          child: child ?? const SizedBox(),
        );
        if (!ref.watch(appLargeTextProvider)) return page;
        return MediaQuery(
          data: media.copyWith(textScaler: _LargeTextScaler(media.textScaler)),
          child: page,
        );
      },
      locale: ref.watch(appLocaleProvider),
      routerConfig: ref.watch(appRouterProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}

/// The phone's own buttons under the app, in the colours of the app's theme.
/// From Android 15 on the app is drawn behind them, so only the icons and the
/// missing veil count there.
SystemUiOverlayStyle phoneButtonBar(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return SystemUiOverlayStyle(
    systemNavigationBarColor: HaqPalette.of(context).bar,
    systemNavigationBarIconBrightness: dark
        ? Brightness.light
        : Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );
}

class _LargeTextScaler extends TextScaler {
  const _LargeTextScaler(this.base);
  final TextScaler base;

  @override
  double scale(double fontSize) => base.scale(fontSize) * 1.2;

  @override
  double get textScaleFactor => base.scale(1) * 1.2;
}
