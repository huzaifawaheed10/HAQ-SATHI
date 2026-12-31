import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/domain/book_pages.dart';

/// A page with 10 letters on a line. Each line is 10 high.
double _height(String text) => (text.length / 10).ceil() * 10;

List<String> _parts(
  String text, {
  double first = 100,
  double next = 100,
  int? into,
}) => bookParts(text, heightOf: _height, first: first, next: next, into: into);

void main() {
  group('the text of an article', () {
    test('that fits is one part', () {
      expect(_parts('One. Two. Three.'), ['One. Two. Three.']);
    });

    test('that is longer is cut between two sentences', () {
      expect(
        _parts('One is short. Two is not. Three is.', first: 30, next: 30),
        ['One is short. Two is not.', 'Three is.'],
      );
    });

    test('has less room on the first page, under the title', () {
      expect(
        _parts('One is short. Two is not. Three is.', first: 20, next: 30),
        ['One is short.', 'Two is not. Three is.'],
      );
    });

    test('ends its Urdu sentences with their own mark', () {
      expect(
        _parts(
          'پہلا جملہ ہے۔ دوسرا جملہ ہے۔ کیا یہ تیسرا ہے؟',
          first: 30,
          next: 30,
        ),
        ['پہلا جملہ ہے۔ دوسرا جملہ ہے۔', 'کیا یہ تیسرا ہے؟'],
      );
    });

    test('keeps numbers such as 1.5 in one piece', () {
      expect(_parts('It costs 1.5 or more. Not less.', first: 30, next: 30), [
        'It costs 1.5 or more.',
        'Not less.',
      ]);
    });

    test('is cut between two words where a sentence has no room', () {
      expect(_parts('aaaa bbbb cccc dddd eeee ffff.', first: 10, next: 20), [
        'aaaa bbbb',
        'cccc dddd eeee ffff.',
      ]);
    });

    test('loses nothing', () {
      final text = [
        for (var i = 0; i < 40; i++) 'Sentence $i says ${'more ' * (i % 7)}.',
      ].join(' ');
      for (final room in [20.0, 50.0, 130.0]) {
        final parts = _parts(text, first: room, next: room);
        expect(parts.join(' '), text);
        for (final part in parts) {
          expect(_height(part), lessThanOrEqualTo(room), reason: part);
        }
      }
    });
  });

  group('into a number of parts', () {
    test('it is cut so that they are about equally long', () {
      const text = 'aaaa aaaa. bbbb bbbb. cccc cccc. dddd dddd.';
      expect(_parts(text), [text]);
      expect(_parts(text, into: 2), [
        'aaaa aaaa. bbbb bbbb.',
        'cccc cccc. dddd dddd.',
      ]);
    });

    test('no sentence is broken for it', () {
      expect(_parts('Only one. And two.', into: 5), ['Only one.', 'And two.']);
    });
  });

  group('the openings of a book', () {
    BookText text(String words, double room) =>
        BookText(words, heightOf: _height, first: room, next: room);

    test('have both languages at the same place', () {
      final pages = BookPages.sideBySide(
        text('One is short. Two is not. Three is.', 30),
        text('پہلا جملہ ہے۔ دوسرا جملہ ہے۔', 40),
      );
      expect(pages, hasLength(2));
      expect(pages.map((page) => page.english), [
        'One is short. Two is not.',
        'Three is.',
      ]);
      expect(pages.map((page) => page.urdu), [
        'پہلا جملہ ہے۔',
        'دوسرا جملہ ہے۔',
      ]);
      expect(pages.map((page) => page.first), [true, false]);
    });

    test('are empty on one side when a language has no more to say', () {
      final pages = BookPages.sideBySide(
        text('One is short. Two is not. Three is.', 20),
        text('ایک۔', 20),
      );
      expect(pages.map((page) => page.urdu), ['ایک۔', '', '']);
    });

    test('have one language after the other where only one page has room', () {
      List<BookPage> pages({required bool urduFirst}) => BookPages.oneByOne(
        text('One is short. Two is not. Three is.', 30),
        text('ایک۔', 30),
        urduFirst: urduFirst,
      );
      expect(pages(urduFirst: false), const [
        BookPage(english: 'One is short. Two is not.', first: true),
        BookPage(english: 'Three is.', first: false),
        BookPage(urdu: 'ایک۔', first: true),
      ]);
      expect(pages(urduFirst: true).map((page) => page.urdu), [
        'ایک۔',
        null,
        null,
      ]);
    });
  });
}
