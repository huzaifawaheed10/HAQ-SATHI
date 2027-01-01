import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// The two projects from before 2 January 2027. A release never talks to them.
/// Kept as fingerprints so that a release holds neither address.
const _notForRelease = {
  'b91439a7f46f225d82e3272ebba611a0e2a92db4a71f71c63f751acbf1dc1a00',
  'ef83e886cae930f392ad7ba83459e7e1c54f79ebb099b8c9beb151e7fc9322af',
};

/// The one project that the whole team uses. A debug build accepts no other.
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
    this.release = false,
  });

  final String expectedKeySha256;

  /// The rules for real users. A release build always uses them. They accept
  /// the shared project.
  final bool release;

  SupabaseConfig validate({
    required String url,
    required String publishableKey,
  }) {
    if (url.isEmpty || publishableKey.isEmpty) {
      throw const SupabaseConfigException(SupabaseConfigIssue.missing);
    }

    // The constant comes first so that the compiler leaves the development
    // address out of a release.
    if (kReleaseMode || release) {
      _checkForRelease(url, publishableKey);
      return SupabaseConfig._(url: url, publishableKey: publishableKey);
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

  static void _checkForRelease(String url, String publishableKey) {
    if (!RegExp(r'^https://[a-z0-9]{20}\.supabase\.co$').hasMatch(url) ||
        _notForRelease.contains(sha256.convert(utf8.encode(url)).toString())) {
      throw const SupabaseConfigException(SupabaseConfigIssue.project);
    }
    if (!RegExp(r'^sb_publishable_[A-Za-z0-9_-]{12,}$')
        .hasMatch(publishableKey)) {
      throw const SupabaseConfigException(SupabaseConfigIssue.publishableKey);
    }
  }
}
