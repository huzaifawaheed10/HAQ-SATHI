import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';

List<Map<String, Object?>> _read(String path) => [
  for (final item in jsonDecode(File(path).readAsStringSync()) as List)
    (item as Map).cast<String, Object?>(),
];

const _numbers = [
  '8', '9', '9A', '10', '10A', '11', '12', '13', '14', '15', '16', '17', '18',
  '19', '19A', '20', '21', '22', '23', '24', '25', '25A', '26', '27', '28', //
];

void main() {
  final shipped = _read('assets/content/articles_draft_UNREVIEWED.json');
  final articles = shipped.map(RightsArticle.fromJson).toList();

  test('all 25 articles of the chapter are there, in order', () {
    expect([for (final a in articles) a.no], _numbers);
  });

  test('each has its exact text and the page of the official PDF', () {
    var last = 29;
    for (final article in articles) {
      expect(article.official, isNotEmpty, reason: article.no);
      expect(article.pdfPage, inInclusiveRange(last, 38), reason: article.no);
      last = article.pdfPage!;
      // No footnote numbers, amendment brackets or marks of left-out words.
      expect(article.official, isNot(matches(r'[\[\]*¹²³]')));
    }
  });

  test('the exact text is not changed by what was left out around it', () {
    String official(String no) =>
        articles.singleWhere((a) => a.no == no).official;
    expect(
      official('9'),
      'No person shall be deprived of life or liberty save in accordance '
      'with law.',
    );
    expect(official('25'), contains('on the basis of sex.\n'));
    expect(official('10'), contains('from, the enemy, or who is acting'));
  });

  test('each has a summary in both languages, keywords, and no reviewer', () {
    for (final (index, article) in articles.indexed) {
      expect(article.simpleEn, isNotEmpty, reason: article.no);
      expect(article.simpleUr, matches('[\u0600-\u06ff]'), reason: article.no);
      expect(article.keywords, isNotEmpty, reason: article.no);
      expect(shipped[index]['reviewedBy'], isNull, reason: article.no);
    }
  });

  test('the twelve earlier summaries are as they were', () {
    final earlier = _read('content/articles_draft_UNREVIEWED.json');
    expect(earlier, hasLength(12));
    for (final old in earlier) {
      final now = shipped.singleWhere((a) => a['no'] == old['no']);
      for (final key in ['title', 'simpleEn', 'simpleUr']) {
        expect(now[key], old[key], reason: '${old['no']} $key');
      }
      // Search words were added to them, and none was taken away.
      expect(now['keywords'], containsAll(old['keywords']! as List));
    }
  });
}
