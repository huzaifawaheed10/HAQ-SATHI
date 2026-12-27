import 'package:flutter/foundation.dart';

/// Registered only by the Android debug manifest.
const developmentAndroidOAuthRedirect =
    'com.huzaifawaheed.haqsathi.dev://auth/callback';

/// The web address of the release sign-in link, from the production settings.
const authLinkHost = String.fromEnvironment('AUTH_LINK_HOST');

/// Where Google sign-in comes back to: a scheme of its own in a debug build,
/// the verified https link in a release.
String? androidOAuthRedirect({
  bool debug = kDebugMode,
  bool release = kReleaseMode,
  String linkHost = authLinkHost,
}) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
  if (debug) return developmentAndroidOAuthRedirect;
  if (release && linkHost.isNotEmpty) return 'https://$linkHost/auth/callback';
  return null;
}

/// Whether a link that opened the app is the answer of this build's sign-in.
bool isAndroidOAuthCallback(Uri uri) => kDebugMode
    ? isDevelopmentAndroidOAuthCallback(uri)
    : isReleaseAndroidOAuthCallback(uri, linkHost: authLinkHost);

bool isReleaseAndroidOAuthCallback(Uri uri, {required String linkHost}) =>
    uri.scheme == 'https' &&
    uri.host == linkHost &&
    uri.path == '/auth/callback' &&
    _isAnswer(uri);

/// Accept only the PKCE authorization-code or provider-error forms understood
/// by the installed SDK. Never log or manually exchange the response.
bool isDevelopmentAndroidOAuthCallback(Uri uri) =>
    uri.scheme == 'com.huzaifawaheed.haqsathi.dev' &&
    uri.host == 'auth' &&
    uri.path == '/callback' &&
    _isAnswer(uri);

bool _isAnswer(Uri uri) {
  if (uri.hasPort ||
      uri.userInfo.isNotEmpty ||
      (uri.hasQuery && uri.hasFragment) ||
      (!uri.hasQuery && !uri.hasFragment)) {
    return false;
  }

  try {
    final params = uri.hasFragment
        ? Uri(query: uri.fragment).queryParametersAll
        : uri.queryParametersAll;
    if (params.isEmpty ||
        params.values.any(
          (values) =>
              values.length != 1 ||
              values.single.isEmpty ||
              values.single.contains('%') ||
              values.single.contains(RegExp(r'[\x00-\x1f\x7f]')),
        )) {
      return false;
    }
    if (params.length == 1 && params.containsKey('code')) {
      return !uri.hasFragment &&
          RegExp(r'^[A-Za-z0-9._~-]+$').hasMatch(params['code']!.single);
    }
    const allowedErrors = {'error', 'error_code', 'error_description'};
    return params.containsKey('error') &&
        params.keys.every(allowedErrors.contains);
  } on FormatException {
    return false;
  }
}
