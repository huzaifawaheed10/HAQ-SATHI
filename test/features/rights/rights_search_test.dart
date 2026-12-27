import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/domain/rights_search.dart';

import '../../support/content_files.dart';

final _articles = [
  for (final item in jsonDecode(File(draftFilePath).readAsStringSync()) as List)
    RightsArticle.fromJson((item as Map).cast<String, Object?>()),
];

List<String> _found(String query) => [
  for (final article in searchArticles(_articles, query)) article.no,
];

/// What a person types, and the article that must come first.
const _phrases = <(String, String)>[
  // The owner's examples.
  ('police arrested my brother', '10'),
  ('پولیس نے میرے بھائی کو گرفتار کیا', '10'),
  ('police ne mere bhai ko pakar liya', '10'),
  ('پولیس گھر میں گھس گئی', '14'),
  ('عورت', '25'),
  // Single words that found nothing before.
  ('گرفتاری', '10'),
  ('پولیس', '10'),
  ('وکیل', '10'),
  ('تشدد', '14'),
  // Arrest and what follows.
  ('he was taken into custody without a warrant', '10'),
  ('giraftari ke baad wakeel se milne nahi diya', '10'),
  ('میرے والد کو پولیس اٹھا کر لے گئی', '10'),
  ('police forced him to sign a confession', '13'),
  ('زبردستی اقبالِ جرم کروایا گیا', '13'),
  ('zabardasti bayan par dastakhat karwaye', '13'),
  ('my case did not get a fair hearing', '10A'),
  ('عدالت میں منصفانہ سماعت نہیں ہوئی', '10A'),
  // Home, body and life.
  ('police entered our house at night', '14'),
  ('police ghar mein ghus gayi', '14'),
  ('police ne us par tashaddud kiya', '14'),
  ('پولیس نے ہمارے گھر پر چھاپہ مارا', '14'),
  ('someone threatened to kill me', '9'),
  ('مجھے جان سے مارنے کی دھمکی ملی', '9'),
  ('jaan se marne ki dhamki', '9'),
  ('the factory is polluting our water', '9A'),
  ('ہمارا پانی آلودہ ہے', '9A'),
  // Work and property.
  ('bonded labour at a brick kiln', '11'),
  ('بچوں سے مزدوری کروائی جا رہی ہے', '11'),
  ('jabri mashaqqat karwate hain', '11'),
  ('I want to start a business', '18'),
  ('مجھے دکان کھولنی ہے', '18'),
  ('karobar shuru karna hai', '18'),
  ('can I buy property in another province', '23'),
  ('meri zameen par qabza ho gaya', '24'),
  ('ہماری زمین پر قبضہ ہو گیا', '24'),
  ('the government took my land without compensation', '24'),
  ('sarkari naukri mein quota', '27'),
  ('سرکاری نوکری میں امتیاز', '27'),
  // Freedoms.
  ('can I move to another city', '15'),
  ('we want to hold a protest', '16'),
  ('ہم احتجاج کرنا چاہتے ہیں', '16'),
  ('can I form a union at work', '17'),
  ('siyasi jamat banani hai', '17'),
  ('bolne ki azadi', '19'),
  ('مجھے سوشل میڈیا پر بولنے سے روکا گیا', '19'),
  ('I want information from government records', '19A'),
  ('maloomat chahiye', '19A'),
  // Religion, education, equality, language.
  ('they stopped us from worship in our church', '20'),
  ('مسجد میں عبادت سے روکا گیا', '20'),
  ('mazhabi tax dene par majboor', '21'),
  ('school forces my child to take religious classes', '22'),
  ('women are not treated equally', '25'),
  ('عورتوں کے ساتھ امتیاز', '25'),
  ('aurat ke saath imtiaz', '25'),
  ('بچوں کے لیے مفت تعلیم', '25A'),
  ('bachon ki muft taleem', '25A'),
  ('they did not let us enter the park', '26'),
  ('ہمیں پارک میں داخل نہیں ہونے دیا', '26'),
  ('we want classes in our mother tongue', '28'),
  ('ہماری مادری زبان', '28'),
  ('a law against fundamental rights', '8'),
  ('punished under a new law for an old act', '12'),
  // The owner's misses of 28 December 2026.
  ('police ne mara', '14'),
  ('پولیس نے مجھے مارا', '14'),
  ('شوہر مجھے مارتا ہے', '14'),
  ('mera shohar mujhe marta hai', '14'),
  ('honour killing', '9'),
  ('double jeopardy', '13'),
  ('ek jurm ki do dafa saza', '13'),
];

void main() {
  test('every article has Urdu and Roman Urdu search words', () {
    for (final article in _articles) {
      expect(article.keywordsUr, isNotEmpty, reason: article.no);
      expect(article.keywordsRoman, isNotEmpty, reason: article.no);
      for (final word in article.keywordsUr) {
        expect(word, matches('[\u0600-\u06ff]'), reason: article.no);
      }
      for (final word in article.keywordsRoman) {
        expect(word, matches(r'^[a-z0-9 ]+$'), reason: article.no);
      }
    }
  });

  for (final (query, no) in _phrases) {
    test('"$query" shows Article $no first', () {
      expect(_found(query).take(1), [no]);
    });
  }

  test('nonsense and common words alone show nothing', () {
    for (final query in [
      'asdfgh qwerty',
      'purple elephant dancing',
      'ٹلا ٹلا بلبلا',
      'zzz',
      'my the',
      'نے کو',
      'ne ko',
      '!!!',
    ]) {
      expect(_found(query), isEmpty, reason: query);
    }
  });

  test('the words of job 9 put their article first', () {
    for (final (query, article) in [
      ('double punishment', '13'),
      ('harassment', '14'),
      ('ہراساں', '14'),
      // As a person would type it in a sentence.
      ('my boss is harassing me', '14'),
      ('مجھے ہراساں کیا جا رہا ہے', '14'),
    ]) {
      expect(_found(query).firstOrNull, article, reason: query);
    }
  });

  test('Arabic letter forms and diacritics are the same word', () {
    // Arabic yeh and kaf, and a zabar and a pesh.
    expect(_found('گرفتاري').first, '10');
    expect(_found('وكيل').first, '10');
    expect(_found('گَرفتاری').first, '10');
    expect(_found('پُولیس').first, '10');
  });

  test('a number, a part of a word and an empty box work as before', () {
    for (final query in ['10', 'Art. 10', 'article 10', 'آرٹیکل ۱۰']) {
      expect(_found(query).take(1), ['10'], reason: query);
    }
    expect(_found('arres'), contains('10'));
    expect(_found(''), [for (final a in _articles) a.no]);
  });
}
