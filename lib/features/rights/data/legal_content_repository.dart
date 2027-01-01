import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/legal_content.dart';

final class CachedLegalContentRepository implements LegalContentRepository {
  const CachedLegalContentRepository(this._client, this._store, [this._assets]);

  static const _cacheKey = 'published_content_v1';
  static const assetPath = 'assets/content/published.json';

  final SupabaseClient _client;
  final SharedPreferences _store;
  final AssetBundle? _assets;

  @override
  Future<LegalContent> stored() async {
    final cached = _store.getString(_cacheKey);
    if (cached != null) {
      try {
        return parseLegalContent(cached);
      } catch (_) {
        await _store.remove(_cacheKey);
      }
    }
    return parseLegalContent(
      await (_assets ?? rootBundle).loadString(assetPath),
    );
  }

  @override
  Future<LegalContent> refresh() => guardRemote(() async {
    final (articles, guides, helplines) = await (
      _client
          .from('article_versions')
          .select(articleColumns)
          .eq('status', 'published'),
      _client
          .from('guide_versions')
          .select('content_en, content_ur, reviewer_name')
          .eq('guide_key', 'arrest')
          .eq('status', 'published'),
      _client
          .from('helplines')
          .select('id, name_en, name_ur, phone, jurisdiction')
          .eq('active', true)
          .not('verified_at', 'is', null)
          .order('name_en'),
    ).wait;
    final encoded = jsonEncode({
      'articles': articles,
      'guide': guides.firstOrNull,
      'helplines': helplines,
    });
    final content = parseLegalContent(encoded);
    await _store.setString(_cacheKey, encoded);
    return content;
  });
}

const articleColumns =
    'article_no, version, title, title_ur, official_text, summary_en, '
    'summary_ur, keywords_en, keywords_ur, source_page, amendment_label, '
    'reviewer_name, reviewed_at, status';

Article parseArticle(Map<String, dynamic> row) => Article(
  number: row['article_no'] as String,
  version: row['version'] as int,
  titleEn: row['title'] as String,
  titleUr: row['title_ur'] as String? ?? '',
  officialText: row['official_text'] as String,
  summaryEn: row['summary_en'] as String,
  summaryUr: row['summary_ur'] as String,
  keywordsEn: _strings(row['keywords_en']),
  keywordsUr: _strings(row['keywords_ur']),
  sourcePage: row['source_page'] as int?,
  amendment: row['amendment_label'] as String? ?? '',
  reviewer: row['reviewer_name'] as String? ?? '',
  reviewedAt: DateTime.tryParse(row['reviewed_at'] as String? ?? ''),
);

LegalContent parseLegalContent(String source) {
  final json = jsonDecode(source) as Map<String, dynamic>;
  final articles = [
    for (final row
        in (json['articles'] as List<dynamic>).cast<Map<String, dynamic>>())
      // Content without a named reviewer is never shown, whatever its origin.
      if ((row['reviewer_name'] as String? ?? '').trim().isNotEmpty)
        parseArticle(row),
  ]..sort((a, b) => compareArticleNumbers(a.number, b.number));
  final guide = json['guide'] as Map<String, dynamic>?;
  return LegalContent(
    articles: articles,
    guide: guide == null || (guide['reviewer_name'] as String? ?? '').isEmpty
        ? null
        : ArrestGuide(
            english: parseGuideSections(guide['content_en']),
            urdu: parseGuideSections(guide['content_ur']),
            reviewer: guide['reviewer_name'] as String,
          ),
    helplines: [
      for (final row
          in (json['helplines'] as List<dynamic>).cast<Map<String, dynamic>>())
        Helpline(
          id: row['id'] as String,
          nameEn: row['name_en'] as String,
          nameUr: row['name_ur'] as String,
          phone: row['phone'] as String,
          jurisdiction: row['jurisdiction'] as String,
        ),
    ],
  );
}

List<String> _strings(Object? value) =>
    (value as List<dynamic>? ?? const []).cast<String>();

List<GuideSection> parseGuideSections(Object? content) => [
  for (final section
      in ((content! as Map<String, dynamic>)['sections'] as List<dynamic>)
          .cast<Map<String, dynamic>>())
    GuideSection(
      title: section['title'] as String,
      items: _strings(section['items']),
    ),
];
