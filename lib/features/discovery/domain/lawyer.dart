import 'dart:math' as math;

final class PracticeArea {
  const PracticeArea({
    required this.id,
    required this.nameEn,
    required this.nameUr,
  });

  final int id;
  final String nameEn;
  final String nameUr;

  String name({required bool urdu}) => urdu ? nameUr : nameEn;
}

/// A public lawyer profile. Contact details are never part of it.
final class Lawyer {
  const Lawyer({
    required this.id,
    required this.name,
    required this.city,
    required this.experienceYears,
    required this.feePaisa,
    required this.available,
    required this.takesFreeCases,
    required this.areas,
    required this.languages,
    required this.courts,
    this.bio,
    this.education,
    this.officeAddress,
    this.officeHours,
    this.caseHighlights,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String name;
  final String city;
  final int experienceYears;
  final int feePaisa;
  final bool available;
  final bool takesFreeCases;
  final List<PracticeArea> areas;
  final List<String> languages;
  final List<String> courts;
  final String? bio;
  final String? education;
  final String? officeAddress;
  final String? officeHours;
  final String? caseHighlights;
  final double? latitude;
  final double? longitude;

  /// The office pin, or the city centre when no pin was published.
  ({double latitude, double longitude})? get place =>
      latitude != null && longitude != null
      ? (latitude: latitude!, longitude: longitude!)
      : cityCentres[city.trim().toLowerCase()];

  bool get hasPin => latitude != null && longitude != null;
}

enum ExperienceBand {
  under1(0, 1),
  from1(1, 5),
  from5(5, 10),
  from10(10, 15),
  from15(15, 1000);

  const ExperienceBand(this.from, this.to);

  final int from;
  final int to;

  bool contains(int years) => years >= from && years < to;
}

final class LawyerFilter {
  const LawyerFilter({
    this.query = '',
    this.city,
    this.experience = const {},
    this.maxDistanceKm,
    this.maxFeePaisa,
    this.areaIds = const {},
    this.languages = const {},
    this.freeOnly = false,
    this.availableOnly = true,
  });

  final String query;
  final String? city;
  final Set<ExperienceBand> experience;
  final int? maxDistanceKm;
  final int? maxFeePaisa;
  final Set<int> areaIds;
  final Set<String> languages;
  final bool freeOnly;
  final bool availableOnly;

  LawyerFilter withQuery(String query) => _copy(query: query);
  LawyerFilter withCity(String? city) => _copy(city: () => city);
  LawyerFilter withAreas(Set<int> areaIds) => _copy(areaIds: areaIds);

  LawyerFilter _copy({
    String? query,
    String? Function()? city,
    Set<int>? areaIds,
  }) => LawyerFilter(
    query: query ?? this.query,
    city: city == null ? this.city : city(),
    experience: experience,
    maxDistanceKm: maxDistanceKm,
    maxFeePaisa: maxFeePaisa,
    areaIds: areaIds ?? this.areaIds,
    languages: languages,
    freeOnly: freeOnly,
    availableOnly: availableOnly,
  );
}

typedef RankedLawyer = ({Lawyer lawyer, double? distanceKm});

/// Filters and sorts on the phone, so a citizen's position is never uploaded.
List<RankedLawyer> rankLawyers(
  List<Lawyer> lawyers,
  LawyerFilter filter, {
  ({double latitude, double longitude})? origin,
}) {
  final query = filter.query.trim().toLowerCase();
  final from = origin ?? cityCentres[filter.city?.trim().toLowerCase()];
  final result = <RankedLawyer>[];
  for (final lawyer in lawyers) {
    final place = lawyer.place;
    final distance = from == null || place == null
        ? null
        : distanceKm(from, place);
    final searchable = [
      lawyer.name,
      lawyer.city,
      ...lawyer.courts,
      for (final area in lawyer.areas) ...[area.nameEn, area.nameUr],
    ].join(' ').toLowerCase();
    final matches =
        (query.isEmpty || searchable.contains(query)) &&
        // With a live position, distance decides instead of the city name.
        (origin != null ||
            filter.city == null ||
            lawyer.city.trim().toLowerCase() ==
                filter.city!.trim().toLowerCase()) &&
        (filter.experience.isEmpty ||
            filter.experience.any(
              (band) => band.contains(lawyer.experienceYears),
            )) &&
        (filter.maxDistanceKm == null ||
            (distance != null && distance <= filter.maxDistanceKm!)) &&
        (filter.maxFeePaisa == null ||
            lawyer.feePaisa <= filter.maxFeePaisa!) &&
        (filter.areaIds.isEmpty ||
            lawyer.areas.any((area) => filter.areaIds.contains(area.id))) &&
        (filter.languages.isEmpty ||
            lawyer.languages.any(filter.languages.contains)) &&
        (!filter.freeOnly || lawyer.takesFreeCases) &&
        (!filter.availableOnly || lawyer.available);
    if (matches) result.add((lawyer: lawyer, distanceKm: distance));
  }
  result.sort((a, b) {
    final byDistance = (a.distanceKm ?? double.infinity).compareTo(
      b.distanceKm ?? double.infinity,
    );
    return byDistance != 0
        ? byDistance
        : a.lawyer.name.compareTo(b.lawyer.name);
  });
  return result;
}

double distanceKm(
  ({double latitude, double longitude}) a,
  ({double latitude, double longitude}) b,
) {
  double radians(double degrees) => degrees * math.pi / 180;
  final dLat = radians(b.latitude - a.latitude);
  final dLng = radians(b.longitude - a.longitude);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(radians(a.latitude)) *
          math.cos(radians(b.latitude)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * 6371 * math.asin(math.min(1, math.sqrt(h)));
}

/// Approximate centres, used only when there is no pin or live position.
const cityCentres = <String, ({double latitude, double longitude})>{
  'peshawar': (latitude: 34.015, longitude: 71.525),
  'islamabad': (latitude: 33.684, longitude: 73.048),
  'rawalpindi': (latitude: 33.565, longitude: 73.017),
  'lahore': (latitude: 31.520, longitude: 74.359),
  'karachi': (latitude: 24.861, longitude: 67.010),
  'quetta': (latitude: 30.180, longitude: 66.975),
  'faisalabad': (latitude: 31.450, longitude: 73.135),
  'multan': (latitude: 30.158, longitude: 71.524),
  'hyderabad': (latitude: 25.396, longitude: 68.358),
  'sukkur': (latitude: 27.705, longitude: 68.857),
  'gujranwala': (latitude: 32.188, longitude: 74.195),
  'sialkot': (latitude: 32.493, longitude: 74.531),
  'sargodha': (latitude: 32.084, longitude: 72.671),
  'bahawalpur': (latitude: 29.396, longitude: 71.683),
  'abbottabad': (latitude: 34.169, longitude: 73.222),
  'mardan': (latitude: 34.198, longitude: 72.040),
  'swat': (latitude: 34.773, longitude: 72.360),
  'nowshera': (latitude: 34.016, longitude: 71.975),
  'charsadda': (latitude: 34.149, longitude: 71.742),
  'kohat': (latitude: 33.587, longitude: 71.442),
  'bannu': (latitude: 32.986, longitude: 70.604),
  'dera ismail khan': (latitude: 31.832, longitude: 70.902),
  'muzaffarabad': (latitude: 34.370, longitude: 73.471),
  'gilgit': (latitude: 35.920, longitude: 74.308),
};

const cityNames = [
  'Peshawar', 'Islamabad', 'Rawalpindi', 'Lahore', 'Karachi', 'Quetta', //
  'Faisalabad', 'Multan', 'Hyderabad', 'Sukkur', 'Gujranwala', 'Sialkot',
  'Sargodha', 'Bahawalpur', 'Abbottabad', 'Mardan', 'Swat', 'Nowshera',
  'Charsadda', 'Kohat', 'Bannu', 'Dera Ismail Khan', 'Muzaffarabad', 'Gilgit',
];

/// Language codes lawyers can list, with their own names.
const spokenLanguages = {
  'ur': 'اردو',
  'en': 'English',
  'ps': 'پښتو',
  'pa': 'پنجابی',
  'sd': 'سنڌي',
  'bal': 'بلوچی',
};

abstract interface class LawyerDirectory {
  Future<List<PracticeArea>> practiceAreas();
  Future<List<Lawyer>> listed();
  Future<void> report(
    String reporterId,
    String lawyerId,
    String reason,
    String? details,
  );
}
