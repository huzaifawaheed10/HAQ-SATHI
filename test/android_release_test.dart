import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What a build for Google Play is made of. The build itself is checked by
/// making one; these keep the settings from drifting.
void main() {
  String read(String path) =>
      File(path)
          .readAsStringSync()
          .replaceAll(RegExp('<!--.*?-->', dotAll: true), '');
  final gradle = read('android/app/build.gradle.kts');

  test('the app id is ours, and a debug build keeps its own', () {
    expect(gradle, contains('applicationId = "com.huzaifawaheed.haqsathi"'));
    expect(gradle, contains('applicationIdSuffix = ".dev"'));
    expect(gradle, isNot(contains('com.example')));
  });

  test('it targets Android 16 (API 36) or higher', () {
    expect(gradle, contains('targetSdk = maxOf(36, flutter.targetSdkVersion)'));
  });

  test('every build may use the internet', () {
    expect(
      read('android/app/src/main/AndroidManifest.xml'),
      contains('android.permission.INTERNET'),
    );
  });

  test('signing comes from key.properties, which git ignores', () {
    expect(gradle, contains('key.properties'));
    expect(gradle, contains('android/key.properties is missing'));
    expect(read('android/.gitignore'), contains('key.properties'));
  });

  test('the settings for real users stay out of git', () {
    expect(read('.gitignore'), contains('/supabase.production.json'));
  });

  test('a release uses the shared project only', () {
    expect(gradle, contains('dart-defines'));
    expect(gradle, contains('must be the address of the shared project'));
  });

  test('a real upload refuses the unreviewed drafts', () {
    final upload = gradle.substring(gradle.indexOf('if (!notForUpload) {'));
    expect(upload, contains('if (showDrafts) {'));
    expect(upload, contains('SHOW_DRAFTS is only for a build with'));
  });

  test('a release verifies its sign-in link', () {
    final manifest = read('android/app/src/release/AndroidManifest.xml');
    expect(manifest, contains('android:autoVerify="true"'));
    expect(manifest, contains('android:scheme="https"'));
    expect(manifest, contains(r'android:host="${authLinkHost}"'));
    expect(manifest, contains('android:path="/auth/callback"'));
    // The development scheme stays with the debug build.
    expect(manifest, isNot(contains('haqsathi.dev')));
  });

  group('the look', () {
    const res = 'android/app/src/main/res';

    /// Width and height, from the header of a PNG file.
    (int, int) size(String path) {
      final bytes = File(path).readAsBytesSync();
      int at(int i) =>
          bytes[i] << 24 |
          bytes[i + 1] << 16 |
          bytes[i + 2] << 8 |
          bytes[i + 3];
      return (at(16), at(20));
    }

    test('the name under the icon is HaqSathi', () {
      expect(
        read('android/app/src/main/AndroidManifest.xml'),
        contains('android:label="HaqSathi"'),
      );
    });

    test('the icon comes in every size and as an adaptive icon', () {
      for (final (density, pixels) in [
        ('mdpi', 48),
        ('hdpi', 72),
        ('xhdpi', 96),
        ('xxhdpi', 144),
        ('xxxhdpi', 192),
      ]) {
        expect(size('$res/mipmap-$density/ic_launcher.png'), (pixels, pixels));
      }
      final adaptive = read('$res/mipmap-anydpi-v26/ic_launcher.xml');
      expect(adaptive, contains('@color/ic_launcher_background'));
      expect(adaptive, contains('@drawable/ic_launcher_foreground'));
      expect(adaptive, contains('<monochrome'));
    });

    test('the opening screen shows the icon on green, not white', () {
      for (final folder in ['drawable', 'drawable-v21']) {
        final launch = read('$res/$folder/launch_background.xml');
        expect(launch, contains('@color/ic_launcher_background'));
        expect(launch, contains('@drawable/ic_launcher_foreground'));
      }
      expect(
        read('$res/values-v31/styles.xml'),
        contains('android:windowSplashScreenBackground'),
      );
    });
  });
}
