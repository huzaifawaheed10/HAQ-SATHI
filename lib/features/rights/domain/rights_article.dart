/// One draft constitutional summary. Never a legal reference on its own:
/// the content is unreviewed until a qualified legal reviewer approves it.
final class RightsArticle {
  const RightsArticle({
    required this.no,
    required this.title,
    required this.category,
    required this.keywords,
    required this.simpleEn,
    required this.simpleUr,
    this.official = '',
    this.pdfPage,
    this.reviewedBy,
    this.keywordsUr = const [],
    this.keywordsRoman = const [],
  });

  final String no;
  final String title;
  final String category;

  /// English words to find it by.
  final List<String> keywords;

  /// The same in Urdu, and in Urdu written in Latin letters. For search only.
  final List<String> keywordsUr;
  final List<String> keywordsRoman;
  final String simpleEn;
  final String simpleUr;

  /// The words of the Article in the official PDF, without footnotes and
  /// amendment brackets. Empty when they could not be taken for certain.
  final String official;

  /// Its first page in that PDF.
  final int? pdfPage;

  /// Who approved it as a legal reviewer. Null while it is a draft.
  final String? reviewedBy;

  factory RightsArticle.fromJson(Map<String, Object?> json) {
    String text(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Missing $key');
      }
      return value.trim();
    }

    List<String> words(Object? list) => [
      if (list is List)
        for (final word in list)
          if (word is String && word.trim().isNotEmpty) word.trim(),
    ];

    if (json['keywords'] is! List) {
      throw const FormatException('Missing keywords');
    }
    return RightsArticle(
      no: text('no'),
      title: text('title'),
      category: text('category'),
      keywords: words(json['keywords']),
      keywordsUr: words(json['keywordsUr']),
      keywordsRoman: words(json['keywordsRoman']),
      simpleEn: text('simpleEn'),
      simpleUr: text('simpleUr'),
      official: (json['official'] as String? ?? '').trim(),
      pdfPage: json['pdfPage'] as int?,
      reviewedBy: switch (json['reviewedBy']) {
        final String name when name.trim().isNotEmpty => name.trim(),
        _ => null,
      },
    );
  }
}

abstract interface class RightsContentRepository {
  Future<List<RightsArticle>> articles();
}
