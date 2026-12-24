import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_bootstrap.dart';
import 'app/bootstrap_error_app.dart';
import 'app/haqsathi_app.dart';
import 'features/auth/data/development_oauth_callback.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  final failure = await initializeAppSupabase(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
    initialize: (config) async {
      await Supabase.initialize(
        url: config.url,
        publishableKey: config.publishableKey,
        debug: false,
        authOptions: FlutterAuthClientOptions(
          // The SDK owns the PKCE verifier and callback exchange.
          detectSessionInUriPredicate: usesDevelopmentAndroidOAuthRedirect
              ? isDevelopmentAndroidOAuthCallback
              : null,
        ),
      );
    },
  );

  runApp(
    failure == null
        ? const ProviderScope(child: HaqSathiApp())
        : BootstrapErrorApp(failure: failure),
  );
}
