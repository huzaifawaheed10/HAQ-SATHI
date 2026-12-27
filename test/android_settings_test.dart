import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String read(String path) =>
      File('android/app/src/main/$path')
          .readAsStringSync()
          .replaceAll(RegExp('<!--.*?-->', dotAll: true), '');

  test('the list of recent apps does not show the last screen', () {
    // Android 13 and later. Screenshots are not blocked.
    final activity = read('kotlin/com/huzaifawaheed/haqsathi/MainActivity.kt');
    expect(activity, contains('setRecentsScreenshotEnabled(false)'));
    expect(activity, isNot(contains('FLAG_SECURE')));
  });

  test('reminders survive a restart and use no exact alarm', () {
    final manifest = read('AndroidManifest.xml');
    expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    expect(manifest, contains('ScheduledNotificationReceiver'));
    expect(manifest, contains('ScheduledNotificationBootReceiver'));
    expect(manifest, contains('android.intent.action.BOOT_COMPLETED'));
    expect(manifest, isNot(contains('EXACT_ALARM')));
    expect(read('res/drawable/ic_notification.xml'), contains('<vector'));
    expect(read('res/raw/keep.xml'), contains('@drawable/ic_notification'));
  });

  // The stored session signs a person in without a password, and the app
  // remembers which lawyer a request or a report was about.
  group('what the app stores stays on the phone:', () {
    test('every build is left out of backups', () {
      expect(
        read('AndroidManifest.xml'),
        contains('android:allowBackup="false"'),
      );
    });

    test('nothing moves to a new phone', () {
      expect(
        read('AndroidManifest.xml'),
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );
      final rules = read('res/xml/data_extraction_rules.xml');
      expect(rules, isNot(contains('<include')));
      for (final way in ['cloud-backup', 'device-transfer']) {
        final part = rules.split('<$way>').last.split('</$way>').first;
        for (final place in [
          'root',
          'file',
          'database',
          'sharedpref',
          'external',
        ]) {
          expect(
            part,
            contains('<exclude domain="$place" path="." />'),
            reason: '$way, $place',
          );
        }
      }
    });
  });
}
