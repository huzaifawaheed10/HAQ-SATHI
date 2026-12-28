import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/places/distance.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_search.dart';

const _peshawar = (latitude: 34.008, longitude: 71.578);
const _family = PracticeCategory(id: 3, nameEn: 'Family', nameUr: 'خاندانی');
const _tax = PracticeCategory(id: 11, nameEn: 'Tax', nameUr: 'ٹیکس');

DirectoryLawyer _lawyer(
  String id, {
  String? name,
  String? city = 'Peshawar',
  int years = 5,
  int fee = 100000,
  bool free = false,
  bool available = true,
  double? rating,
  int ratings = 0,
  MapPoint? pin,
  List<PracticeCategory> categories = const [],
  List<String> languages = const [],
}) => DirectoryLawyer(
  id: id,
  name: name ?? 'Synthetic $id',
  city: city,
  experienceYears: years,
  feePaisa: fee,
  proBono: free,
  available: available,
  categories: categories,
  languages: languages,
  ratingAverage: rating,
  ratingCount: ratings,
  officePin: pin,
);

void main() {
  List<String> ids(
    List<DirectoryLawyer> lawyers,
    LawyerFilters filters, {
    MapPoint? from,
    String city = '',
  }) => [
    for (final found in searchLawyers(lawyers, filters, from: from, city: city))
      found.lawyer.id,
  ];

  test('measures the way through the air', () {
    expect(kilometresBetween(_peshawar, _peshawar), 0);
    // Peshawar to Islamabad and to Karachi.
    expect(
      kilometresBetween(_peshawar, (latitude: 33.721, longitude: 73.043)),
      closeTo(139, 2),
    );
    expect(
      kilometresBetween(_peshawar, (latitude: 24.861, longitude: 67.01)),
      closeTo(1105, 10),
    );
  });

  group('a distance', () {
    test('counts from the office, or from the centre of the city', () {
      final lawyers = [
        _lawyer('pin', pin: (latitude: 34.018, longitude: 71.578)),
        _lawyer('city', city: 'اسلام آباد'),
        _lawyer('typed', city: 'A village'),
        _lawyer('none', city: null),
      ];
      final found = searchLawyers(
        lawyers,
        const LawyerFilters(),
        from: _peshawar,
      );
      final byId = {for (final one in found) one.lawyer.id: one};
      expect(byId['pin']!.kilometres, closeTo(1.1, .05));
      expect(byId['pin']!.fromOffice, isTrue);
      expect(byId['city']!.kilometres, closeTo(139, 2));
      expect(byId['city']!.fromOffice, isFalse);
      expect(byId['typed']!.kilometres, isNull);
      expect(byId['none']!.kilometres, isNull);
    });

    test('is not known without a location', () {
      expect(
        searchLawyers([_lawyer('a')], const LawyerFilters()).single.kilometres,
        isNull,
      );
    });
  });

  group('the order', () {
    test('is the nearest first, and an unknown place last', () {
      expect(
        ids(
          [
            _lawyer('unknown', city: null),
            _lawyer('far', city: 'Karachi'),
            _lawyer('b', name: 'B'),
            _lawyer('a', name: 'A'),
            _lawyer('near', pin: (latitude: 34.0081, longitude: 71.5781)),
          ],
          const LawyerFilters(),
          from: (latitude: 34.0081, longitude: 71.5781),
          // The place counts, not the city.
          city: 'Karachi',
        ),
        ['near', 'a', 'b', 'far', 'unknown'],
      );
    });

    test('without a location is the chosen city first, then by name', () {
      final lawyers = [
        _lawyer('none', name: 'A', city: null),
        _lawyer('lahore', name: 'B', city: 'Lahore'),
        _lawyer('z', name: 'Z', city: 'پشاور'),
        _lawyer('m', name: 'm'),
        _lawyer('unnamed', name: ''),
      ];
      expect(ids(lawyers, const LawyerFilters(), city: 'Peshawar'), [
        'm',
        'z',
        'unnamed',
        'lahore',
        'none',
      ]);
      expect(ids(lawyers, const LawyerFilters()), [
        'none',
        'lahore',
        'm',
        'z',
        'unnamed',
      ]);
    });
  });

  group('a filter', () {
    test('on the name finds a part of it', () {
      final lawyers = [
        _lawyer('a', name: 'Adv. Synthetic Khan'),
        _lawyer('b', name: 'Adv. Other'),
        _lawyer('c', name: ''),
      ];
      List<String> named(String name) => [
        for (final found in searchLawyers(
          lawyers,
          const LawyerFilters(),
          name: name,
        ))
          found.lawyer.id,
      ];
      expect(named(' KHAN '), ['a']);
      expect(named('adv'), ['b', 'a']);
      expect(named('%'), isEmpty);
      expect(named(''), hasLength(3));
    });

    test('on the area, the language and free cases', () {
      final lawyers = [
        _lawyer('a', categories: [_family], languages: ['ur', 'en']),
        _lawyer('b', categories: [_tax, _family], languages: ['ps']),
        _lawyer('c', categories: [_tax], free: true),
      ];
      expect(ids(lawyers, const LawyerFilters(categoryId: 3)), ['a', 'b']);
      expect(
        ids(
          lawyers,
          LawyerFilters(
            languageMask:
                DirectoryLanguage.english.bit | DirectoryLanguage.pashto.bit,
          ),
        ),
        ['a', 'b'],
      );
      expect(ids(lawyers, const LawyerFilters(freeOnly: true)), ['c']);
    });

    test('on the fee keeps a fee that is the same', () {
      final lawyers = [
        _lawyer('a', fee: 0),
        _lawyer('b'),
        _lawyer('c', fee: 100001),
      ];
      expect(ids(lawyers, const LawyerFilters(maximumFeePaisa: 100000)), [
        'a',
        'b',
      ]);
      expect(ids(lawyers, const LawyerFilters(maximumFeePaisa: 0)), ['a']);
    });

    test('on the experience has no year in two groups and leaves none out', () {
      for (var years = 0; years <= 60; years++) {
        final groups = ExperienceRange.values.where(
          (range) => ids([
            _lawyer('a', years: years),
          ], LawyerFilters(experienceMask: range.bit)).isNotEmpty,
        );
        expect(groups, hasLength(1), reason: '$years');
      }
      final lawyers = [
        for (final y in [0, 4, 5, 20]) _lawyer('$y', years: y),
      ];
      expect(
        ids(
          lawyers,
          LawyerFilters(
            experienceMask:
                ExperienceRange.underOne.bit | ExperienceRange.fiveToNine.bit,
          ),
        ),
        ['0', '5'],
      );
    });

    test('on the rating leaves out a lawyer without one', () {
      final lawyers = [
        _lawyer('a', rating: 4.5, ratings: 2),
        _lawyer('b', rating: 4, ratings: 9),
        _lawyer('c', rating: 3.9, ratings: 9),
        _lawyer('d'),
      ];
      expect(ids(lawyers, const LawyerFilters(minimumRating: 4)), ['a', 'b']);
      expect(ids(lawyers, const LawyerFilters(minimumRating: 4.5)), ['a']);
      expect(ids(lawyers, const LawyerFilters()), hasLength(4));
    });

    test('on the availability is on at first', () {
      final lawyers = [_lawyer('a'), _lawyer('b', available: false)];
      expect(ids(lawyers, const LawyerFilters()), ['a']);
      expect(ids(lawyers, const LawyerFilters(availableOnly: false)), [
        'a',
        'b',
      ]);
    });

    test('on the distance needs a location', () {
      final lawyers = [
        _lawyer('near'),
        _lawyer('far', city: 'Islamabad'),
        _lawyer('unknown', city: null),
      ];
      const filters = LawyerFilters(maximumKm: 10);
      expect(ids(lawyers, filters, from: _peshawar), ['near']);
      expect(ids(lawyers, filters), hasLength(3));
    });
  });

  test('top lawyers: the best rating, then the most experience', () {
    final lawyers = [
      _lawyer('new', years: 40),
      _lawyer('newer', years: 2),
      _lawyer('good', rating: 4.9, ratings: 1, years: 3),
      _lawyer('good and long', rating: 4.9, ratings: 1, years: 12),
      _lawyer('fair', rating: 3, ratings: 50, years: 30),
      _lawyer('away', rating: 5, ratings: 50, available: false),
    ];
    expect(
      [for (final one in topLawyers(lawyers)) one.id],
      ['good and long', 'good', 'fair', 'new', 'newer'],
    );
    expect(topLawyers(lawyers, limit: 2), hasLength(2));
  });

  group('filters kept on the phone', () {
    const filters = LawyerFilters(
      categoryId: 3,
      maximumFeePaisa: 200000,
      experienceMask: 6,
      languageMask: 1,
      minimumRating: 4.5,
      maximumKm: 10,
      freeOnly: true,
      availableOnly: false,
    );

    test('come back as they were', () {
      expect(LawyerFilters.fromJson(filters.toJson()), filters);
      expect(
        LawyerFilters.fromJson(const LawyerFilters().toJson()),
        const LawyerFilters(),
      );
      expect(filters, isNot(const LawyerFilters()));
      expect(filters.isEmpty, isFalse);
      expect(const LawyerFilters().isEmpty, isTrue);
    });

    test('that nobody could have chosen are not used', () {
      for (final change in <String, Object>{
        'km': 7,
        'rating': 9,
        'experience': 64,
        'languages': -1,
        'fee': -1,
        'category': 'x',
        'free': 'yes',
      }.entries) {
        expect(
          () => LawyerFilters.fromJson({
            ...filters.toJson(),
            change.key: change.value,
          }),
          throwsFormatException,
          reason: change.key,
        );
      }
    });

    test('change one at a time', () {
      expect(
        filters.copyWith(categoryId: () => null, freeOnly: false),
        const LawyerFilters(
          maximumFeePaisa: 200000,
          experienceMask: 6,
          languageMask: 1,
          minimumRating: 4.5,
          maximumKm: 10,
          availableOnly: false,
        ),
      );
    });
  });
}
