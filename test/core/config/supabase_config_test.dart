import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/config/supabase_config.dart';

void main() {
  const fixtureKey = 'sb_publishable_synthetic_test_key_123';
  const configuredUrl = String.fromEnvironment('SUPABASE_URL');
  const configuredKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  final validator = SupabaseConfigValidator(
    expectedKeySha256: sha256.convert(utf8.encode(fixtureKey)).toString(),
  );

  void expectIssue(String url, String key, SupabaseConfigIssue issue) {
    expect(
      () => validator.validate(url: url, publishableKey: key),
      throwsA(
        isA<SupabaseConfigException>().having(
          (error) => error.issue,
          'issue',
          issue,
        ),
      ),
    );
  }

  test('accepts the development URL and matching publishable key', () {
    final config = validator.validate(
      url: developmentSupabaseUrl,
      publishableKey: fixtureKey,
    );
    expect(config.url, developmentSupabaseUrl);
    expect(config.publishableKey, fixtureKey);
  });

  test('rejects missing URL or key', () {
    expectIssue('', fixtureKey, SupabaseConfigIssue.missing);
    expectIssue(developmentSupabaseUrl, '', SupabaseConfigIssue.missing);
  });

  test('rejects malformed or altered development URLs', () {
    for (final url in [
      'not-a-url',
      'http://rsfpmwlugsoyxbapcdil.supabase.co',
      '$developmentSupabaseUrl/extra',
      '$developmentSupabaseUrl?other=value',
      'https://rsfpmwlugsoyxbapcdil.supabase.co.example.test',
    ]) {
      expectIssue(url, fixtureKey, SupabaseConfigIssue.project);
    }
  });

  test('rejects the protected original project', () {
    expectIssue(
      'https://qhcritemlfkjzujqcqij.supabase.co',
      fixtureKey,
      SupabaseConfigIssue.project,
    );
  });

  test('rejects the retired development project', () {
    expectIssue(
      'https://sobgiohswfmnifhkynbu.supabase.co',
      fixtureKey,
      SupabaseConfigIssue.project,
    );
  });

  test('rejects malformed, privileged or mismatched keys', () {
    for (final key in [
      'not-a-key',
      'sb_secret_synthetic_privileged_key',
      'sb_publishable_wrong_project_key_123',
      '$fixtureKey ',
    ]) {
      expectIssue(
        developmentSupabaseUrl,
        key,
        SupabaseConfigIssue.publishableKey,
      );
    }
  });

  test('production validator rejects a well-formed key not on the pin', () {
    expect(
      () => const SupabaseConfigValidator().validate(
        url: developmentSupabaseUrl,
        publishableKey: fixtureKey,
      ),
      throwsA(isA<SupabaseConfigException>()),
    );
  });

  test(
    'the local development build matches the production validator pin',
    () {
      expect(
        () => const SupabaseConfigValidator().validate(
          url: configuredUrl,
          publishableKey: configuredKey,
        ),
        returnsNormally,
      );
    },
    skip: configuredUrl.isEmpty && configuredKey.isEmpty
        ? 'Run with the ignored development dart-define file to check its pin.'
        : false,
  );
}
