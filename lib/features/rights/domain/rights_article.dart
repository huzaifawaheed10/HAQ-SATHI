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
  });

  final String no;
  final String title;
  final String category;
  final List<String> keywords;
  final String simpleEn;
  final String simpleUr;

  /// The words of the Article in the official PDF, without footnotes and
  /// amendment brackets. Empty when they could not be taken for certain.
  final String official;

  /// Its first page in that PDF.
  final int? pdfPage;

  factory RightsArticle.fromJson(Map<String, Object?> json) {
    String text(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Missing $key');
      }
      return value.trim();
    }

    final keywords = json['keywords'];
    if (keywords is! List) throw const FormatException('Missing keywords');
    return RightsArticle(
      no: text('no'),
      title: text('title'),
      category: text('category'),
      keywords: [
        for (final keyword in keywords)
          if (keyword is String && keyword.trim().isNotEmpty) keyword.trim(),
      ],
      simpleEn: text('simpleEn'),
      simpleUr: text('simpleUr'),
      official: (json['official'] as String? ?? '').trim(),
      pdfPage: json['pdfPage'] as int?,
    );
  }

  /// Case-insensitive match on number, title, keywords and English summary.
  bool matches(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final numberNeedle = needle.replaceFirst(
      RegExp(r'^(art\.?|article)\s*'),
      '',
    );
    if (no.toLowerCase() == numberNeedle) return true;
    return title.toLowerCase().contains(needle) ||
        simpleEn.toLowerCase().contains(needle) ||
        keywords.any((keyword) => keyword.toLowerCase().contains(needle));
  }
}

abstract interface class RightsContentRepository {
  Future<List<RightsArticle>> articles();
}
