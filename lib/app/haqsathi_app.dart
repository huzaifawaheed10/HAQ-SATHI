import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/platform/reminder_service.dart';
import '../core/settings/app_settings.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/domain/session.dart';
import '../features/auth/presentation/session_providers.dart';
import '../features/cases/domain/legal_case.dart';
import '../features/cases/presentation/case_providers.dart';
import '../features/notifications/presentation/notification_bell.dart';
import '../features/requests/presentation/request_providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'router/app_router.dart';

class HaqSathiApp extends ConsumerStatefulWidget {
  const HaqSathiApp({super.key});

  @override
  ConsumerState<HaqSathiApp> createState() => _HaqSathiAppState();
}

class _HaqSathiAppState extends ConsumerState<HaqSathiApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // There is no push service, so look for news when the app is reopened.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (ref.read(userIdProvider) == null) return;
        ref.invalidate(notificationsProvider);
        ref.invalidate(consultationsProvider);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _syncReminders(AsyncValue<List<LegalCase>> cases, Locale locale) {
    final verified =
        ref.read(sessionProvider).value?.status?.lawyerStatus ==
        LawyerStatus.verified;
    // Keep existing reminders while offline or still loading.
    if (!verified || cases.isLoading || !cases.hasValue || cases.hasError) {
      return;
    }
    final l = lookupAppLocalizations(locale);
    ref.read(reminderServiceProvider).replaceAll([
      for (final item in cases.requireValue)
        if (item.reminderAt case final time?)
          HearingReminder(
            caseId: item.id,
            fireAt: time,
            title: l.reminderTitle,
            body: '${item.title} · ${item.court}',
          ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final locale =
        settings.locale ??
        basicLocaleListResolution(
          WidgetsBinding.instance.platformDispatcher.locales,
          AppLocalizations.supportedLocales,
        );
    final urdu = locale.languageCode == 'ur';
    ref.listen(myCasesProvider, (_, cases) => _syncReminders(cases, locale));
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light, urdu: urdu),
      darkTheme: AppTheme.build(Brightness.dark, urdu: urdu),
      themeMode: settings.themeMode,
      locale: locale,
      routerConfig: ref.watch(appRouterProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final system = MediaQuery.textScalerOf(context).scale(1);
        final scale = settings.largeText ? math.max(system, 1.0) * 1.2 : system;
        return MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(math.min(scale, 2))),
          child: child!,
        );
      },
    );
  }
}
