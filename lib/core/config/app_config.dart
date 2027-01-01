import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Public build-time values. None of these is a secret.
final class AppConfig {
  const AppConfig({required this.supabaseUrl, required this.supabaseKey});

  static const applicationId = 'com.haqsathi.app';
  static const authRedirect = '$applicationId://login-callback';

  /// Consent text version shipped in this build; see `consent*` in the ARB files.
  static const consentVersion = 'privacy-safety-v1';

  /// Hosted policy page. The same policy is always readable inside the app.
  static const privacyPolicyUrl = String.fromEnvironment('PRIVACY_POLICY_URL');
  static const supportEmail = String.fromEnvironment('SUPPORT_EMAIL');

  final String supabaseUrl;
  final String supabaseKey;
}

final appConfigProvider = Provider<AppConfig>(
  (ref) => const AppConfig(supabaseUrl: '', supabaseKey: ''),
);
