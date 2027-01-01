import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/app_bootstrap.dart';
import 'package:haqsathi/core/config/supabase_config.dart';

void main() {
  const key = 'sb_publishable_synthetic_test_key_123';
  const production = 'https://abcdefghijklmnopqrst.supabase.co';
  const validator = SupabaseConfigValidator(release: true);

  SupabaseConfigIssue? issue(String url, String publishableKey) {
    try {
      validator.validate(url: url, publishableKey: publishableKey);
      return null;
    } on SupabaseConfigException catch (error) {
      return error.issue;
    }
  }

  test('a release accepts the shared and another Supabase project', () {
    expect(issue(developmentSupabaseUrl, key), isNull);
    expect(issue(production, key), isNull);
  });

  test('a release refuses the two projects from before', () {
    for (final url in [
      'https://sobgiohswfmnifhkynbu.supabase.co',
      'https://qhcritemlfkjzujqcqij.supabase.co',
    ]) {
      expect(issue(url, key), SupabaseConfigIssue.project, reason: url);
    }
  });

  test('a release refuses other addresses and secret keys', () {
    expect(
      issue('http://abcdefghijklmnopqrst.supabase.co', key),
      SupabaseConfigIssue.project,
    );
    expect(issue('$production.example.test', key), SupabaseConfigIssue.project);
    expect(
      issue(production, 'sb_secret_synthetic_test_key_123'),
      SupabaseConfigIssue.publishableKey,
    );
    expect(issue('', key), SupabaseConfigIssue.missing);
  });

  test('a release build starts with its own project', () async {
    String? started;
    final failure = await initializeAppSupabase(
      url: production,
      publishableKey: key,
      developmentBuild: false,
      releaseBuild: true,
      initialize: (config) async => started = config.url,
    );
    expect(failure, isNull);
    expect(started, production);
  });
}
