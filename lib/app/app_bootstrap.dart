import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/config/supabase_config.dart';
import '../core/network/request_limit.dart';

enum BootstrapFailure {
  missingConfig,
  project,
  publishableKey,
  initialization,
  unsupportedBuild,
}

/// Validates before initialization and does not propagate SDK error details.
Future<BootstrapFailure?> initializeAppSupabase({
  required String url,
  required String publishableKey,
  required Future<void> Function(SupabaseConfig config) initialize,
  SupabaseConfigValidator? validator,
  bool developmentBuild = kDebugMode,
  bool releaseBuild = kReleaseMode,
}) async {
  // A profile build has no project of its own.
  if (!developmentBuild && !releaseBuild) {
    return BootstrapFailure.unsupportedBuild;
  }
  final SupabaseConfig config;
  try {
    config = (validator ?? SupabaseConfigValidator(release: releaseBuild))
        .validate(url: url, publishableKey: publishableKey);
  } on SupabaseConfigException catch (error) {
    return switch (error.issue) {
      SupabaseConfigIssue.missing => BootstrapFailure.missingConfig,
      SupabaseConfigIssue.project => BootstrapFailure.project,
      SupabaseConfigIssue.publishableKey => BootstrapFailure.publishableKey,
    };
  }

  // Before the SDK makes its HTTP client.
  HttpOverrides.global = ConnectionLimit();
  try {
    await initialize(config);
    return null;
  } catch (_) {
    return BootstrapFailure.initialization;
  }
}
