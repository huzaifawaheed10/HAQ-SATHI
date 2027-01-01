import 'legal_content.dart';

/// Deterministic, offline keyword matching. It never invents an answer: text
/// with no meaningful overlap returns an empty list.
List<Article> matchArticles(
  String situation,
  List<Article> articles, {
  int limit = 5,
}) {
  final text = normalizeText(situation);
  if (text.isEmpty) return const [];
  final words = text.split(' ').map(_stem).toSet();
  final padded = ' $text ';
  final mentioned = RegExp(r'(?:article|art|آرٹیکل|دفعہ) ?(\d{1,2} ?[a-z]?)\b')
      .allMatches(text)
      .map((match) => match.group(1)!.replaceAll(' ', '').toUpperCase())
      .toSet();

  final scored = <(Article, int)>[];
  for (final article in articles) {
    var score = mentioned.contains(article.number.toUpperCase()) ? 100 : 0;
    for (final keyword in {...article.keywordsEn, ...article.keywordsUr}) {
      final phrase = normalizeText(keyword);
      if (phrase.isEmpty) continue;
      if (phrase.contains(' ')) {
        if (padded.contains(' $phrase ')) score += 5;
      } else if (words.contains(_stem(phrase))) {
        score += 3;
      }
    }
    for (final word in normalizeText(
      '${article.titleEn} ${article.titleUr}',
    ).split(' ')) {
      if (word.length > 3 &&
          !_ignored.contains(word) &&
          words.contains(_stem(word))) {
        score += 1;
      }
    }
    // A single weak title word is not enough to call an article relevant.
    if (score >= 3) scored.add((article, score));
  }
  scored.sort((a, b) {
    final byScore = b.$2.compareTo(a.$2);
    return byScore != 0
        ? byScore
        : compareArticleNumbers(a.$1.number, b.$1.number);
  });
  return [for (final (article, _) in scored.take(limit)) article];
}

const _ignored = {
  'right', 'rights', 'freedom', 'protection', 'against', 'with', 'from', //
  'person', 'citizens', 'laws', 'other',
};

/// Lower-cases, unifies Arabic/Urdu letter variants and drops punctuation.
String normalizeText(String input) => input
    .toLowerCase()
    .replaceAll(RegExp('[يى]'), 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll(RegExp('[ةۃ]'), 'ہ')
    .replaceAll(RegExp('[أإ]'), 'ا')
    // Short-vowel marks and joiners do not change the word.
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640\u200B-\u200F]'), '')
    .replaceAll(RegExp(r"['’]"), '')
    .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF]+|[؟،۔؛]+'), ' ')
    .trim()
    .replaceAll(RegExp(' +'), ' ');

/// Light English stemming so "arrests" and "arresting" match "arrest".
String _stem(String word) {
  if (!RegExp(r'^[a-z]+$').hasMatch(word)) return word;
  for (final suffix in const ['ing', 'ed', 'es', 's']) {
    if (word.length - suffix.length >= 4 && word.endsWith(suffix)) {
      return word.substring(0, word.length - suffix.length);
    }
  }
  return word;
}
