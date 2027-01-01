/// One reviewed article of the Constitution.
final class Article {
  const Article({
    required this.number,
    required this.version,
    required this.titleEn,
    required this.titleUr,
    required this.officialText,
    required this.summaryEn,
    required this.summaryUr,
    required this.keywordsEn,
    required this.keywordsUr,
    required this.sourcePage,
    required this.amendment,
    required this.reviewer,
    required this.reviewedAt,
  });

  final String number;
  final int version;
  final String titleEn;
  final String titleUr;
  final String officialText;
  final String summaryEn;
  final String summaryUr;
  final List<String> keywordsEn;
  final List<String> keywordsUr;
  final int? sourcePage;
  final String amendment;
  final String reviewer;
  final DateTime? reviewedAt;

  String title({required bool urdu}) =>
      urdu && titleUr.isNotEmpty ? titleUr : titleEn;
  String summary({required bool urdu}) => urdu ? summaryUr : summaryEn;
}

final class GuideSection {
  const GuideSection({required this.title, required this.items});

  final String title;
  final List<String> items;
}

final class ArrestGuide {
  const ArrestGuide({
    required this.english,
    required this.urdu,
    required this.reviewer,
  });

  final List<GuideSection> english;
  final List<GuideSection> urdu;
  final String reviewer;
}

final class Helpline {
  const Helpline({
    required this.id,
    required this.nameEn,
    required this.nameUr,
    required this.phone,
    required this.jurisdiction,
  });

  final String id;
  final String nameEn;
  final String nameUr;
  final String phone;
  final String jurisdiction;
}

/// Reviewed public content, usable without internet once downloaded.
final class LegalContent {
  const LegalContent({
    required this.articles,
    required this.guide,
    required this.helplines,
  });

  static const empty = LegalContent(articles: [], guide: null, helplines: []);

  final List<Article> articles;
  final ArrestGuide? guide;
  final List<Helpline> helplines;
}

abstract interface class LegalContentRepository {
  /// The last downloaded content, or the reviewed content in the app package.
  Future<LegalContent> stored();

  /// Downloads the current published content and stores it on the phone.
  Future<LegalContent> refresh();
}

/// Orders 8, 9, 9A, 10, 10A, 11 …
int compareArticleNumbers(String a, String b) {
  (int, String) key(String value) {
    final match = RegExp(r'^(\d+)(.*)$').firstMatch(value);
    return match == null
        ? (999, value)
        : (int.parse(match.group(1)!), match.group(2)!);
  }

  final (numberA, suffixA) = key(a);
  final (numberB, suffixB) = key(b);
  return numberA != numberB ? numberA - numberB : suffixA.compareTo(suffixB);
}
