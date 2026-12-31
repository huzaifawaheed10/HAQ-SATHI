import 'dart:math' as math;

/// The text of one opening of the book: English on the left page and Urdu on
/// the right one. Where only one page has room, it has one of them.
final class BookPage {
  const BookPage({this.english, this.urdu, required this.first});

  /// Null on a page of the other language alone. Empty when this language has
  /// no more to say.
  final String? english;
  final String? urdu;

  /// Whether the text begins here, under its title.
  final bool first;

  @override
  bool operator ==(Object other) =>
      other is BookPage &&
      other.english == english &&
      other.urdu == urdu &&
      other.first == first;

  @override
  int get hashCode => Object.hash(english, urdu, first);

  @override
  String toString() => '${first ? 'first ' : ''}$english | $urdu';
}

/// One of the two texts of an article, and how much of it has room on a page.
final class BookText {
  const BookText(
    this.text, {
    required this.heightOf,
    required this.first,
    required this.next,
  });
  final String text;

  /// Measures a part of the [text].
  final double Function(String text) heightOf;

  /// The room under the title.
  final double first;

  /// The room of a page without it.
  final double next;

  List<String> parts([int? into]) =>
      bookParts(text, heightOf: heightOf, first: first, next: next, into: into);
}

/// Lays the two texts of an article on the pages of a book.
abstract final class BookPages {
  /// Both languages turn together, so each has as many pages as the longer one
  /// needs.
  static List<BookPage> sideBySide(BookText english, BookText urdu) {
    final count = math.max(english.parts().length, urdu.parts().length);
    final (lefts, rights) = (english.parts(count), urdu.parts(count));
    return [
      for (var i = 0; i < count; i++)
        BookPage(
          english: lefts.elementAtOrNull(i) ?? '',
          urdu: rights.elementAtOrNull(i) ?? '',
          first: i == 0,
        ),
    ];
  }

  /// All of one language, and then all of the other.
  static List<BookPage> oneByOne(
    BookText english,
    BookText urdu, {
    required bool urduFirst,
  }) {
    final lefts = [
      for (final (index, part) in english.parts().indexed)
        BookPage(english: part, first: index == 0),
    ];
    final rights = [
      for (final (index, part) in urdu.parts().indexed)
        BookPage(urdu: part, first: index == 0),
    ];
    return urduFirst ? [...rights, ...lefts] : [...lefts, ...rights];
  }
}

/// Cuts [text] between sentences into parts that have room: the first one in
/// [first], the others in [next]. Only a sentence that has no room on a page is
/// cut between words.
///
/// They are as few as possible. With [into] there are up to so many of them,
/// each as low as possible.
List<String> bookParts(
  String text, {
  required double Function(String text) heightOf,
  required double first,
  required double next,
  int? into,
}) {
  final known = <String, double>{};
  double height(String part) => known[part] ??= heightOf(part);
  final sentences = text
      .trim()
      .split(RegExp(r'(?<=[.!?۔؟])\s+'))
      .where((sentence) => sentence.isNotEmpty)
      .toList();
  final fewest = _fill(sentences, height, first, next, cutWords: true)!;
  if (into == null) return fewest;
  var best = fewest;
  var (low, high) = (0.0, next);
  for (var i = 0; i < 10; i++) {
    final room = (low + high) / 2;
    final parts = _fill(sentences, height, first - (next - room), room);
    if (parts == null || parts.length > into) {
      low = room;
    } else {
      (best, high) = (parts, room);
    }
  }
  return best;
}

/// Null when a sentence has no room and may not be cut.
List<String>? _fill(
  List<String> sentences,
  double Function(String part) height,
  double first,
  double next, {
  bool cutWords = false,
}) {
  final parts = <String>[];
  var part = '';
  bool fits(String text) => height(text) <= (parts.isEmpty ? first : next);
  for (var sentence in sentences) {
    final longer = part.isEmpty ? sentence : '$part $sentence';
    if (fits(longer)) {
      part = longer;
      continue;
    }
    if (part.isNotEmpty) {
      parts.add(part);
      part = '';
    }
    while (!fits(sentence)) {
      if (!cutWords) return null;
      final words = sentence.split(' ');
      if (words.length == 1) break;
      var count = 1;
      while (fits(words.take(count + 1).join(' '))) {
        count++;
      }
      parts.add(words.take(count).join(' '));
      sentence = words.skip(count).join(' ');
    }
    part = sentence;
  }
  return [...parts, if (part.isNotEmpty || parts.isEmpty) part];
}
