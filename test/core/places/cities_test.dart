import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/places/cities.dart';

void main() {
  test('a city typed in Urdu is stored in English', () {
    expect(cityToStore(' پشاور '), 'Peshawar');
    expect(cityToStore('peshawar'), 'Peshawar');
    expect(cityToStore(' Chitral '), 'Chitral');
    expect(cityToStore(''), '');
  });

  test('every city has two names, once each, in the order of the English', () {
    final english = [for (final city in cities) city.en];
    expect(cities, hasLength(28));
    expect(english.toSet(), hasLength(28));
    expect({for (final city in cities) city.ur}, hasLength(28));
    expect(english, [...english]..sort());
    // The four provincial capitals and Islamabad.
    expect(
      english,
      containsAll(['Peshawar', 'Lahore', 'Karachi', 'Quetta', 'Islamabad']),
    );
  });

  test('every city has the place of its centre, in Pakistan', () {
    for (final city in cities) {
      expect(city.lat, inInclusiveRange(23.6, 37.1), reason: city.en);
      expect(city.lng, inInclusiveRange(60.8, 77.9), reason: city.en);
    }
    expect({for (final city in cities) (city.lat, city.lng)}, hasLength(28));
    // Two that can be checked on any map, and the one with an unusual name in
    // GeoNames ("New Mirpur City").
    expect(
      (cityNamed('Peshawar')!.lat, cityNamed('Peshawar')!.lng),
      (34.008, 71.578),
    );
    expect(
      (cityNamed('Karachi')!.lat, cityNamed('Karachi')!.lng),
      (24.861, 67.01),
    );
    expect(
      (cityNamed('Mirpur')!.lat, cityNamed('Mirpur')!.lng),
      (33.148, 73.752),
    );
  });

  test('a city is known in both languages, however it was typed', () {
    for (final typed in ['Peshawar', ' peshawar ', 'پشاور', 'PESHAWAR']) {
      expect(cityNamed(typed)?.en, 'Peshawar', reason: typed);
    }
    expect(cityNamed('اسلام  آباد')?.en, 'Islamabad');
    for (final other in [null, '', '  ', 'Pesh', 'Quetta Road']) {
      expect(cityNamed(other), isNull, reason: '$other');
    }
  });

  test('the label is in the language of the app', () {
    expect(cityLabel('Swabi', urdu: true), 'صوابی');
    expect(cityLabel('صوابی', urdu: false), 'Swabi');
    expect(cityLabel(' Tangi ', urdu: true), 'Tangi');
  });
}
