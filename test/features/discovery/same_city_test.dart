import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';

void main() {
  test('a city counts as the same in English and in Urdu', () {
    expect(sameCity('پشاور', ' peshawar'), isTrue);
    expect(sameCity('Peshawar', 'Mardan'), isFalse);
    expect(sameCity('Chitral', 'chitral '), isTrue);
    expect(sameCity(null, ''), isFalse);
    expect(
      homeCityFirst([
        (id: 'a', city: 'Mardan'),
        (id: 'b', city: 'پشاور'),
        (id: 'c', city: null),
        (id: 'd', city: 'Peshawar'),
      ], 'Peshawar'),
      ['b', 'd', 'a', 'c'],
    );
  });
}
