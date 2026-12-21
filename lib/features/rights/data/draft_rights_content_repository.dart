import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/rights_article.dart';

const draftRightsAssetPath = 'assets/content/articles_draft_UNREVIEWED.json';

final rightsContentRepositoryProvider = Provider<RightsContentRepository>(
  (ref) => const DraftRightsContentRepository(),
);

/// Reads the unreviewed draft fixture only. Never production legal content.
final class DraftRightsContentRepository implements RightsContentRepository {
  const DraftRightsContentRepository({this.bundle});

  final AssetBundle? bundle;

  @override
  Future<List<RightsArticle>> articles() async {
    // Draft content is loaded in debug builds only. Release builds show the
    // empty state until approved content exists.
    if (!kDebugMode) return const [];
    final text = await (bundle ?? rootBundle).loadString(draftRightsAssetPath);
    final decoded = jsonDecode(text);
    if (decoded is! List) {
      throw const FormatException('Draft content must be a list');
    }
    return [
      for (final item in decoded)
        RightsArticle.fromJson((item as Map).cast<String, Object?>()),
    ];
  }
}
