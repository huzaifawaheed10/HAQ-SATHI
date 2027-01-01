import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/app_bootstrap.dart';
import 'package:haqsathi/core/config/supabase_config.dart';

void main() {
  const key = 'sb_publishable_synthetic_test_key_123';
  const validator = SupabaseConfigValidator(release: true);

  SupabaseConfigIssue? issue(String url, String publishableKey) {
    try {
      validator.validate(url: url, publishableKey: publishableKey);
      return null;
    } on SupabaseConfigException catch (error) {
      return error.issue;
    }
  }

  test('a release accepts the shared project', () {
    expect(issue(developmentSupabaseUrl, key), isNull);
  });

  test('a release refuses every other project', () {
    expect(
      issue('https://abcdefghijklmnopqrst.supabase.co', key),
      SupabaseConfigIssue.project,
    );
  });

  test('a release refuses other addresses and secret keys', () {
    expect(
      issue(developmentSupabaseUrl.replaceFirst('https', 'http'), key),
      SupabaseConfigIssue.project,
    );
    expect(
      issue('$developmentSupabaseUrl.example.test', key),
      SupabaseConfigIssue.project,
    );
    expect(
      issue(developmentSupabaseUrl, 'sb_secret_synthetic_test_key_123'),
      SupabaseConfigIssue.publishableKey,
    );
    expect(issue('', key), SupabaseConfigIssue.missing);
  });

  test('a release build starts with the shared project', () async {
    String? started;
    final failure = await initializeAppSupabase(
      url: developmentSupabaseUrl,
      publishableKey: key,
      developmentBuild: false,
      releaseBuild: true,
      initialize: (config) async => started = config.url,
    );
    expect(failure, isNull);
    expect(started, developmentSupabaseUrl);
  });
}
