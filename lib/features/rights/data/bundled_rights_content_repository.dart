import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/rights_article.dart';

/// Articles a legal reviewer has approved. Part of every build.
const reviewedRightsAssetPath = 'assets/content/articles_reviewed.json';

/// The unreviewed drafts. The file is in android/app/src/debug/assets, so only
/// a debug build has it, and a release that is built with SHOW_DRAFTS=true.
/// Gradle refuses that switch for a real upload.
const draftRightsAssetPath = 'assets/content/articles_draft_UNREVIEWED.json';

const _showDrafts = kDebugMode || bool.fromEnvironment('SHOW_DRAFTS');

/// Whether this build shows the drafts, each with the draft mark.
final rightsAreDraftsProvider = Provider<bool>((ref) => _showDrafts);

final rightsContentRepositoryProvider = Provider<RightsContentRepository>(
  (ref) => BundledRightsContentRepository(
    drafts: ref.watch(rightsAreDraftsProvider),
  ),
);

/// Reads the articles that come with the app.
final class BundledRightsContentRepository implements RightsContentRepository {
  const BundledRightsContentRepository({
    this.bundle,
    this.drafts = _showDrafts,
  });

  final AssetBundle? bundle;
  final bool drafts;

  @override
  Future<List<RightsArticle>> articles() async {
    final text = await (bundle ?? rootBundle).loadString(
      drafts ? draftRightsAssetPath : reviewedRightsAssetPath,
    );
    final decoded = jsonDecode(text);
    if (decoded is! List) {
      throw const FormatException('Article content must be a list');
    }
    return [
      for (final item in decoded)
        if (RightsArticle.fromJson((item as Map).cast<String, Object?>())
            case final article when drafts || article.reviewedBy != null)
          article,
    ];
  }
}
