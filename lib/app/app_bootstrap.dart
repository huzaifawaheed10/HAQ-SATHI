import '../core/config/supabase_config.dart';

enum BootstrapFailure { missingConfig, project, publishableKey, initialization }

/// Validates before initialization and does not propagate SDK error details.
Future<BootstrapFailure?> initializeAppSupabase({
  required String url,
  required String publishableKey,
  required Future<void> Function(SupabaseConfig config) initialize,
  SupabaseConfigValidator validator = const SupabaseConfigValidator(),
}) async {
  final SupabaseConfig config;
  try {
    config = validator.validate(url: url, publishableKey: publishableKey);
  } on SupabaseConfigException catch (error) {
    return switch (error.issue) {
      SupabaseConfigIssue.missing => BootstrapFailure.missingConfig,
      SupabaseConfigIssue.project => BootstrapFailure.project,
      SupabaseConfigIssue.publishableKey => BootstrapFailure.publishableKey,
    };
  }

  try {
    await initialize(config);
    return null;
  } catch (_) {
    return BootstrapFailure.initialization;
  }
}
