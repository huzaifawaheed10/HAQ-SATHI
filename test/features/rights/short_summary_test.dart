import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:haqsathi/features/rights/domain/rights_search.dart';
import 'package:haqsathi/features/rights/domain/short_summary.dart';

RightsArticle _article(String no) => RightsArticle(
  no: no,
  title: 'Synthetic $no',
  category: 'police',
  keywords: const ['paper'],
  simpleEn: 'Synthetic summary 10.',
  simpleUr: 'خلاصہ۔',
);

void main() {
  test('a short text stays as it is', () {
    expect(shortSummary('One. Two.'), 'One. Two.');
  });

  test('a long text ends after a whole sentence', () {
    expect(
      shortSummary('One here. Two here. Three.', limit: 20),
      'One here. Two here.',
    );
    expect(
      shortSummary('یہ ایک ہے۔ یہ دو ہے۔ تین۔', limit: 20),
      'یہ ایک ہے۔ یہ دو ہے۔',
    );
    expect(shortSummary('Is it? Yes! No.', limit: 11), 'Is it? Yes!');
  });

  test('the first sentence is never cut', () {
    expect(
      shortSummary('A first sentence that is long. Two.', limit: 10),
      'A first sentence that is long.',
    );
  });

  test('a point inside a number or a word ends no sentence', () {
    expect(
      shortSummary('Pay Rs.1.5 at once. Then wait.', limit: 20),
      'Pay Rs.1.5 at once.',
    );
  });

  test('a number names its article, whatever the summaries say', () {
    final articles = [_article('9'), _article('10'), _article('10A')];
    for (final (query, no) in [
      ('10', '10'),
      (' 10a ', '10A'),
      ('Article 10', '10'),
      ('Art. 9', '9'),
      ('art 9', '9'),
      ('آرٹیکل ۱۰', '10'),
      ('99', null),
      ('paper 10', null),
      ('', null),
    ]) {
      expect(articleNamed(articles, query)?.no, no, reason: query);
    }
  });
}
