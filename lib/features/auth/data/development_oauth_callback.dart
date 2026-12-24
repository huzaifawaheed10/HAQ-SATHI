import 'package:flutter/foundation.dart';

/// The callback is registered only by the Android debug manifest.
const developmentAndroidOAuthRedirect =
    'com.huzaifawaheed.haqsathi.dev://auth/callback';

bool get usesDevelopmentAndroidOAuthRedirect =>
    kDebugMode && !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// Accept only the PKCE authorization-code or provider-error forms understood
/// by the installed SDK. Never log or manually exchange the response.
bool isDevelopmentAndroidOAuthCallback(Uri uri) {
  if (uri.scheme != 'com.huzaifawaheed.haqsathi.dev' ||
      uri.host != 'auth' ||
      uri.path != '/callback' ||
      uri.hasPort ||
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
