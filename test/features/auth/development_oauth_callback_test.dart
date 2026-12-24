import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/development_oauth_callback.dart';

void main() {
  test('only the exact development callback is accepted', () {
    expect(
      isDevelopmentAndroidOAuthCallback(
        Uri.parse('$developmentAndroidOAuthRedirect?code=synthetic'),
      ),
      isTrue,
    );
    for (final value in [
      'com.huzaifawaheed.haqsathi.dev://auth/other?code=synthetic',
      'com.huzaifawaheed.haqsathi.dev://other/callback?code=synthetic',
      'https://auth/callback?code=synthetic',
      'com.huzaifawaheed.haqsathi.dev://auth:123/callback?code=synthetic',
    ]) {
      expect(isDevelopmentAndroidOAuthCallback(Uri.parse(value)), isFalse);
    }
  });

  test('accepts supported PKCE success and provider errors', () {
    for (final suffix in [
      '?code=synthetic-code_123',
      '?error=access_denied&error_code=403&error_description=Denied',
      '#error=access_denied&error_code=403&error_description=Denied',
    ]) {
      expect(
        isDevelopmentAndroidOAuthCallback(
          Uri.parse('$developmentAndroidOAuthRedirect$suffix'),
        ),
        isTrue,
      );
    }
  });

  test('rejects token responses, duplicate and malformed parameters', () {
    for (final suffix in [
      '',
      '?',
      '#',
      '?code=',
      '?code=a&code=b',
      '?code=synthetic&state=unexpected',
      '?code=a#fragment',
      '#code=synthetic',
      '?code=%zz',
      '?code=%0A',
      '?error=access_denied&error=duplicate',
      '#error=access_denied&error=duplicate',
      '#error=access_denied&access_token=synthetic',
      '?error=',
      '?error_code=403',
      '?error=access_denied&extra=x',
      '?error=access_denied&error_description=%zz',
      '?error=access_denied#extra=x',
      '#access_token=synthetic&refresh_token=synthetic',
      '?code=synthetic&access_token=synthetic',
    ]) {
      expect(
        isDevelopmentAndroidOAuthCallback(
          Uri.parse('$developmentAndroidOAuthRedirect$suffix'),
        ),
        isFalse,
        reason: suffix,
      );
    }
  });
}
