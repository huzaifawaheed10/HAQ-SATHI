import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/app_bootstrap.dart';
import 'package:haqsathi/core/config/supabase_config.dart';

void main() {
  const key = 'sb_publishable_synthetic_test_key_123';
  final validator = SupabaseConfigValidator(
    expectedKeySha256: sha256.convert(utf8.encode(key)).toString(),
  );

  test('valid configuration reaches the initializer exactly once', () async {
    var calls = 0;
    final failure = await initializeAppSupabase(
      url: developmentSupabaseUrl,
      publishableKey: key,
      validator: validator,
      initialize: (config) async {
        calls++;
        expect(config.url, developmentSupabaseUrl);
        expect(config.publishableKey, key);
      },
    );
    expect(failure, isNull);
    expect(calls, 1);
  });

  test('the phone gives up connecting after 15 seconds', () async {
    // Without this limit it keeps trying for about two minutes on a weak
    // signal, and the limit of a request only counts once it is connected.
    final before = HttpOverrides.current;
    addTearDown(() => HttpOverrides.global = before);
    late final Duration? limit;
    await initializeAppSupabase(
      url: developmentSupabaseUrl,
      publishableKey: key,
      validator: validator,
      initialize: (_) async {
        final client = HttpClient();
        limit = client.connectionTimeout;
        client.close();
      },
    );
    expect(limit, const Duration(seconds: 15));
  });

  test('invalid configuration never invokes initialization', () async {
    var called = false;
    final failure = await initializeAppSupabase(
      url: 'https://qhcritemlfkjzujqcqij.supabase.co',
      publishableKey: key,
      validator: validator,
      initialize: (_) async => called = true,
    );
    expect(failure, BootstrapFailure.project);
    expect(called, isFalse);
  });

  test('non-debug builds never initialize the development backend', () async {
    var called = false;
    final failure = await initializeAppSupabase(
      url: developmentSupabaseUrl,
      publishableKey: key,
      validator: validator,
      developmentBuild: false,
      initialize: (_) async => called = true,
    );
    expect(failure, BootstrapFailure.unsupportedBuild);
    expect(called, isFalse);
  });

  test(
    'initialization errors are mapped without exposing SDK details',
    () async {
      final failure = await initializeAppSupabase(
        url: developmentSupabaseUrl,
        publishableKey: key,
        validator: validator,
        initialize: (_) async => throw Exception('sensitive-sdk-details'),
      );
      expect(failure, BootstrapFailure.initialization);
      expect(failure.toString(), isNot(contains('sensitive-sdk-details')));
    },
  );
}
