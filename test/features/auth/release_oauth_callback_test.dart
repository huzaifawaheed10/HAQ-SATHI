import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/development_oauth_callback.dart';

void main() {
  const host = 'links.example.test';

  test('a release build returns from sign-in by its https link', () {
    expect(
      androidOAuthRedirect(debug: false, release: true, linkHost: host),
      'https://links.example.test/auth/callback',
    );
    expect(
      androidOAuthRedirect(debug: true, release: false, linkHost: host),
      developmentAndroidOAuthRedirect,
    );
  });

  test('without a link host, and in a profile build, there is none', () {
    expect(
      androidOAuthRedirect(debug: false, release: true, linkHost: ''),
      isNull,
    );
    expect(
      androidOAuthRedirect(debug: false, release: false, linkHost: host),
      isNull,
    );
  });

  test('only the exact https callback is accepted', () {
    bool accepts(String uri) =>
        isReleaseAndroidOAuthCallback(Uri.parse(uri), linkHost: host);

    expect(accepts('https://$host/auth/callback?code=synthetic'), isTrue);
    for (final value in [
      'http://$host/auth/callback?code=synthetic',
      'https://other.example.test/auth/callback?code=synthetic',
      'https://$host/auth/other?code=synthetic',
      'https://$host:444/auth/callback?code=synthetic',
      'https://$host/auth/callback',
      'https://$host/auth/callback#access_token=synthetic',
      '$developmentAndroidOAuthRedirect?code=synthetic',
    ]) {
      expect(accepts(value), isFalse, reason: value);
    }
  });
}
