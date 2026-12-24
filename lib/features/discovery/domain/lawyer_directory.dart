import '../../../core/places/cities.dart';

const directoryPageSize = 20;

/// Inclusive integer-year bounds. A null maximum means no upper limit.
enum ExperienceRange {
  underOne(0, 0),
  oneToFour(1, 4),
  fiveToNine(5, 9),
  tenToFourteen(10, 14),
  fifteenToNineteen(15, 19),
  twentyPlus(20, null);

  const ExperienceRange(this.minimum, this.maximum);
  final int minimum;
  final int? maximum;
  int get bit => 1 << index;
}

enum DirectoryLanguage {
  english('en'),
  urdu('ur'),
  pashto('ps');

  const DirectoryLanguage(this.code);
  final String code;
  int get bit => 1 << index;
}

/// Whole rupees from English or Arabic/Persian digits, converted to minor units.
int? directoryFeePaisa(String input) {
  final normalized = String.fromCharCodes(
    input.trim().runes.map((code) {
      if (code >= 0x660 && code <= 0x669) return code - 0x660 + 48;
      if (code >= 0x6f0 && code <= 0x6f9) return code - 0x6f0 + 48;
      return code;
    }),
  );
  if (!RegExp(r'^\d{1,9}$').hasMatch(normalized)) return null;
  return int.parse(normalized) * 100;
}

typedef DirectoryQuery = ({
  String name,
  String city,
  int? categoryId,
  int? maximumFeePaisa,
  int experienceMask,
  int languageMask,
  bool freeOnly,
  int offset,
});

const DirectoryQuery initialDirectoryQuery = (
  name: '',
  city: '',
  categoryId: null,
  maximumFeePaisa: null,
  experienceMask: 0,
  languageMask: 0,
  freeOnly: false,
  offset: 0,
);

final class PracticeCategory {
  const PracticeCategory({
    required this.id,
    required this.nameEn,
    required this.nameUr,
  });
  final int id;
  final String nameEn;
  final String nameUr;

  String label(String language) => language == 'ur' ? nameUr : nameEn;
}

final class DirectoryLawyer {
  const DirectoryLawyer({
    required this.id,
    required this.name,
    required this.city,
    required this.experienceYears,
    required this.feePaisa,
    required this.proBono,
    required this.categories,
    required this.languages,
    this.available = true,
  });
  final String id;
  final String? name;
  final String? city;
  final int experienceYears;
  final int feePaisa;
  final bool proBono;
  final List<PracticeCategory> categories;
  final List<String> languages;
  final bool available;
}

final class LawyerPortfolio {
  const LawyerPortfolio({
    required this.summary,
    required this.courts,
    this.bio,
    this.education,
    this.caseHighlights,
    this.officeAddress,
    this.officeHours,
    this.officePin,
  });
  final DirectoryLawyer summary;
  final List<String> courts;
  final String? bio;
  final String? education;
  final String? caseHighlights;
  final String? officeAddress;
  final String? officeHours;
  final ({double latitude, double longitude})? officePin;

  /// Only an explicitly shared, validated office pin is eligible for directions.
  Uri? get directionsUri {
    final pin = officePin;
    if (pin == null ||
        !pin.latitude.isFinite ||
        !pin.longitude.isFinite ||
        pin.latitude.abs() > 90 ||
        pin.longitude.abs() > 180) {
      return null;
    }
    return Uri.parse(
      'geo:${pin.latitude},${pin.longitude}?q=${pin.latitude},${pin.longitude}',
    );
  }
}

abstract interface class LawyerPortfolioRepository {
  Future<LawyerPortfolio?> loadPortfolio(String userId, String lawyerId);
}

final class DirectoryPage {
  const DirectoryPage({
    required this.lawyers,
    required this.categories,
    required this.hasMore,
  });
  final List<DirectoryLawyer> lawyers;
  final List<PracticeCategory> categories;
  final bool hasMore;
}

String _cityKey(String? city) =>
    (cityNamed(city)?.en ?? city ?? '').trim().toLowerCase();

/// Whether both are the same city. One of the list counts in English and in
/// Urdu. Capital letters and spaces around a name do not count.
bool sameCity(String? one, String? other) =>
    _cityKey(one).isNotEmpty && _cityKey(one) == _cityKey(other);

/// The ids of [lawyers] with those in [homeCity] first and those without a
/// city last. Within each group they keep their order. No distance is used.
List<String> homeCityFirst(
  Iterable<({String id, String? city})> lawyers,
  String homeCity,
) {
  final near = <String>[], elsewhere = <String>[], unknown = <String>[];
  for (final (:id, :city) in lawyers) {
    final group = _cityKey(city).isEmpty
        ? unknown
        : sameCity(city, homeCity)
        ? near
        : elsewhere;
    group.add(id);
  }
  return [...near, ...elsewhere, ...unknown];
}

abstract interface class LawyerDirectoryRepository {
  /// With a [homeCity], its lawyers come first, then those of other cities,
  /// then those without a city. The order within each group, and the whole
  /// order without a [homeCity], is by name.
  Future<DirectoryPage> search(
    String userId,
    DirectoryQuery query, {
    String? homeCity,
  });
}
