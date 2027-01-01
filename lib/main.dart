import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_bootstrap.dart';
import 'app/bootstrap_error_app.dart';
import 'app/haqsathi_app.dart';
import 'core/config/app_config.dart';
import 'core/settings/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final (font, file) in const [
      ('Inter', 'OFL-inter.txt'),
      ('Plus Jakarta Sans', 'OFL-plusjakartasans.txt'),
      ('Noto Sans Arabic', 'OFL-notosansarabic.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  final store = await SharedPreferences.getInstance();
  final failure = await initializeAppSupabase(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
    initialize: (config) async {
      await Supabase.initialize(
        url: config.url,
        publishableKey: config.publishableKey,
      );
    },
  );

  runApp(
    failure == null
        ? ProviderScope(
            // Screens offer their own retry, so failures are shown at once.
            retry: (_, _) => null,
            overrides: [
              sharedPreferencesProvider.overrideWithValue(store),
              appConfigProvider.overrideWithValue(
                const AppConfig(
                  supabaseUrl: supabaseUrl,
                  supabaseKey: supabasePublishableKey,
                ),
              ),
            ],
            child: const HaqSathiApp(),
          )
        : BootstrapErrorApp(failure: failure),
  );
}
