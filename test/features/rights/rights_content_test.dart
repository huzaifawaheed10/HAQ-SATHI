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

  test('the summaries keep the limits the owner asked for', () {
    final en = {for (final a in articles) a.no: a.simpleEn};
    final ur = {for (final a in articles) a.no: a.simpleUr};
    void has(String no, List<String> english, List<String> urdu) {
      for (final words in english) {
        expect(en[no], contains(words), reason: no);
      }
      for (final words in urdu) {
        expect(ur[no], contains(words), reason: no);
      }
    }

    has(
      '10',
      [
        "without a magistrate's order",
        'Preventive detention',
        'enemy aliens',
      ],
      ['مجسٹریٹ کے حکم کے بغیر', 'احتیاطی نظربندی', 'دشمن'],
    );
    has('13', ['tried or punished', 'accused of an offence'], ['الزام']);
    has('14', ['subject to law'], ['قانون کے تابع']);
    has('15', ['Every citizen', 'remain'], ['ہر شہری']);
    has('16', ['Every citizen', 'public order'], ['ہر شہری', 'امنِ عامہ']);
    has(
      '18',
      ['every citizen', 'qualifications', 'licen', 'competition', 'government'],
      ['ہر شہری', 'اہلیت', 'لائسنس', 'مقابلے', 'حکومت'],
    );
    has(
      '19',
      [
        'press',
        'glory of Islam',
        'security or defence',
        'foreign States',
        'public order',
        'morality',
        'contempt of court',
        'inciting',
      ],
      ['پریس', 'اسلام کی عظمت', 'توہینِ عدالت', 'اکسانے'],
    );
    has('19A', ['subject to law'], ['معقول پابندیوں']);
    has(
      '25',
      ['equal protection', 'women and children'],
      ['مساوی تحفظ', 'خواتین اور بچوں'],
    );
    expect(en['25'], isNot(contains('alone')));
    expect(ur['25'], isNot(contains('صرف')));
    has('25A', ['the way the law sets out'], ['قانون کے مقرر کردہ طریقے']);
  });

  test('the long ones start with one short, plain sentence', () {
    for (final article in articles) {
      if (!['8', '17', '22', '24', '27'].contains(article.no)) continue;
      final first = article.simpleEn.split('. ').first.split(' ').length;
      expect(first, lessThanOrEqualTo(22), reason: article.no);
      expect(
        article.simpleUr.split('۔').first.split(' ').length,
        lessThanOrEqualTo(24),
        reason: article.no,
      );
    }
  });

  test('the copy in content/ is the same as the one in the app', () {
    expect(
      File('content/articles_draft_UNREVIEWED.json').readAsStringSync(),
      File('assets/content/articles_draft_UNREVIEWED.json').readAsStringSync(),
    );
  });
}
