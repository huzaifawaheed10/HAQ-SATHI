import 'dart:convert';

import 'package:crypto/crypto.dart';

/// The only Supabase project allowed by the current development build.
const developmentSupabaseUrl = 'https://rsfpmwlugsoyxbapcdil.supabase.co';

// A fingerprint of the development project's public key, not a credential.
// Update this reviewed pin when the development publishable key is rotated.
const developmentPublishableKeySha256 =
    '64c827a7a8f28cad50c784b57f66b65ce288f30bf8f194ec59f4f4d34078d30e';

enum SupabaseConfigIssue { missing, project, publishableKey }

final class SupabaseConfigException implements Exception {
  const SupabaseConfigException(this.issue);

  final SupabaseConfigIssue issue;
}

final class SupabaseConfig {
  const SupabaseConfig._({required this.url, required this.publishableKey});

  final String url;
  final String publishableKey;
}

/// Validates without network access; the injectable pin supports synthetic tests.
final class SupabaseConfigValidator {
  const SupabaseConfigValidator({
    this.expectedKeySha256 = developmentPublishableKeySha256,
  });

  final String expectedKeySha256;

  SupabaseConfig validate({
    required String url,
    required String publishableKey,
  }) {
    if (url.isEmpty || publishableKey.isEmpty) {
      throw const SupabaseConfigException(SupabaseConfigIssue.missing);
    }

    // Exact comparison rejects alternate schemes, hosts, ports, paths and the
    // protected original project without ever echoing the supplied URL.
    if (url != developmentSupabaseUrl) {
      throw const SupabaseConfigException(SupabaseConfigIssue.project);
    }

    if (!RegExp(r'^sb_publishable_[A-Za-z0-9_-]{12,}$')
            .hasMatch(publishableKey) ||
        sha256.convert(utf8.encode(publishableKey)).toString() !=
            expectedKeySha256) {
      throw const SupabaseConfigException(SupabaseConfigIssue.publishableKey);
    }

    return SupabaseConfig._(url: url, publishableKey: publishableKey);
  }
}
