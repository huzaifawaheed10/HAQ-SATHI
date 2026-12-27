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

  test('a release refuses the development project', () {
    expect(gradle, contains('dart-defines'));
    expect(gradle, contains('must not use the development project'));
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
}
