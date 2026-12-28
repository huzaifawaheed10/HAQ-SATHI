import 'rights_article.dart';

/// Finds articles for what a person typed or said (FR-6): a word, part of a
/// word, a number or a whole sentence in English, Urdu or Roman Urdu. The
/// article that matches the most comes first.
List<RightsArticle> searchArticles(List<RightsArticle> articles, String query) {
  if (query.trim().isEmpty) return articles;
  final text = normaliseSearchText(query);
  final words = _words(text);
  final number = _number(text);
  final found =
      [
        for (final (order, article) in articles.indexed)
          if (_score(article, text.trim(), number, words) case final score
              when score > 0)
            (score: score, order: order, article: article),
      ]..sort((a, b) {
        final most = b.score.compareTo(a.score);
        return most != 0 ? most : a.order.compareTo(b.order);
      });
  return [for (final match in found) match.article];
}

/// What stands after the word "Article", if it is there.
String _number(String text) =>
    text.trim().replaceFirst(RegExp(r'^(article|art\.?|ارٹیکل)\s*'), '');

/// The article that [query] names, as "10A" and "Article 10A" do. Null for
/// anything else, such as a question.
RightsArticle? articleNamed(List<RightsArticle> articles, String query) {
  final number = _number(normaliseSearchText(query));
  for (final article in articles) {
    if (article.no.toLowerCase() == number) return article;
  }
  return null;
}

/// Small letters, Western digits, one form of ی and ک, and no diacritics.
String normaliseSearchText(String text) => text
    .toLowerCase()
    .replaceAll(RegExp('[\u064a\u0649]'), 'ی')
    .replaceAll('\u0643', 'ک')
    .replaceAll(RegExp('[\u0622\u0623\u0625]'), 'ا')
    .replaceAll(
      RegExp(
        '[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u0640\u200c-\u200f]',
      ),
      '',
    )
    .replaceAllMapped(
      RegExp('[\u0660-\u0669\u06f0-\u06f9]'),
      (m) => '${m[0]!.codeUnitAt(0) & 0xf}',
    );

/// Words that say nothing about the subject.
/// English, Urdu (written without diacritics) and Roman Urdu. Some words are
/// both English and Roman Urdu.
final Set<String> _common =
    ('a an the i me my we us our you your he him his she her they them '
            'their it its this that is am are was were be been being has have '
            'had do does did will can could of in on at to for from by with into '
            'and or but if so as not no what how who when want '
            'نے کو کا کی کے میں سے پر ہے ہیں ہوں تھا تھی تھے اور یا یہ وہ میرا '
            'میری میرے ہم ہمارا ہماری ہمارے ہمیں مجھے مجھ اس ان کیا ہو ہوا ہوئی '
            'گیا گئی گئے کر کرنا کرنے رہا رہی رہے دیا دی دیے لیا لی لیے بھی تو '
            'ہی اپنا اپنی اپنے اپ کہ جو نہیں نہ ساتھ '
            'ne ko ka ki ke mein mai se par pe hai hain hun tha thi thay aur ya '
            'ye yeh wo woh mera meri mere hum hamara hamari hamare hamein mujhe '
            'mujh us kya ho hua hui gaya gayi gaye kar karna karne raha rahi '
            'rahe diya di liya li liye bhi to hi apna apni apne aap ap jo nahi '
            'nahin na saath sath ')
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toSet();

/// The police are in most complaints, so what happened counts for more.
const _general = <String>{'police', 'پولیس', 'pulis', 'polis'};

List<String> _words(String text) => [
  for (final word in text.split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)))
    if (word.isNotEmpty && !_common.contains(word)) word,
];

/// The same word, or its English plural.
bool _same(String a, String b) => a == b || a == '${b}s' || b == '${a}s';

int _score(
  RightsArticle article,
  String text,
  String number,
  List<String> words,
) {
  if (article.no.toLowerCase() == number) return 1000;
  final keywords = [
    ...article.keywords,
    ...article.keywordsUr,
    ...article.keywordsRoman,
  ].map(normaliseSearchText).toList();

  // Which of the typed words some keyword of this article covers.
  final covered = <int>{};
  for (final keyword in keywords) {
    // A keyword that starts with a common word, such as "apni zaban", is
    // compared without it, as the typed words are.
    final parts = _words(keyword);
    if (parts.isEmpty) continue;
    for (var at = 0; at + parts.length <= words.length; at++) {
      if (Iterable<int>.generate(parts.length)
          .every((i) => _same(words[at + i], parts[i]))) {
        covered.addAll([for (var i = 0; i < parts.length; i++) at + i]);
      }
    }
  }
  var score = covered.fold(
    0,
    (sum, at) => sum + (_general.contains(words[at]) ? 2 : 4),
  );

  // Part of a word while it is being typed, or words copied from a summary.
  if (words.isNotEmpty &&
      text.length >= 2 &&
      [
        article.title,
        article.simpleEn,
        article.simpleUr,
        ...keywords,
      ].any((part) => normaliseSearchText(part).contains(text))) {
    score += 1;
  }
  return score;
}
