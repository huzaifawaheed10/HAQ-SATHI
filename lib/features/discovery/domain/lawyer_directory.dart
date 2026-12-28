import '../../../core/places/cities.dart';
import '../../../core/places/distance.dart';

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
    this.courts = const [],
    this.available = true,
    this.ratingCount = 0,
    this.ratingAverage,
    this.casesHandled = 0,
    this.officePin,
  });
  final String id;
  final String? name;
  final String? city;
  final int experienceYears;
  final int feePaisa;
  final bool proBono;
  final List<PracticeCategory> categories;
  final List<String> languages;
  final List<String> courts;
  final bool available;

  /// How many citizens rated the lawyer, and their average from 1 to 5. Null
  /// while there is none.
  final int ratingCount;
  final double? ratingAverage;

  /// All cases that the lawyer keeps in HaqSathi.
  final int casesHandled;

  /// The office on the map, only while the lawyer shares it.
  final MapPoint? officePin;
}

final class LawyerPortfolio {
  const LawyerPortfolio({
    required this.summary,
    this.bio,
    this.education,
    this.caseHighlights,
    this.officeAddress,
    this.officeHours,
  });
  final DirectoryLawyer summary;
  final String? bio;
  final String? education;
  final String? caseHighlights;
  final String? officeAddress;
  final String? officeHours;

  /// Only a shared office is eligible for directions.
  Uri? get directionsUri {
    final pin = summary.officePin;
    if (pin == null) return null;
    return Uri.parse(
      'geo:${pin.latitude},${pin.longitude}?q=${pin.latitude},${pin.longitude}',
    );
  }
}

abstract interface class LawyerPortfolioRepository {
  Future<LawyerPortfolio?> loadPortfolio(String userId, String lawyerId);
}

/// Every lawyer that citizens can find, and the areas they work in.
final class LawyerDirectory {
  const LawyerDirectory({required this.lawyers, required this.categories});
  final List<DirectoryLawyer> lawyers;
  final List<PracticeCategory> categories;
}

String _cityKey(String? city) =>
    (cityNamed(city)?.en ?? city ?? '').trim().toLowerCase();

/// Whether both are the same city. One of the list counts in English and in
/// Urdu. Capital letters and spaces around a name do not count.
bool sameCity(String? one, String? other) =>
    _cityKey(one).isNotEmpty && _cityKey(one) == _cityKey(other);

abstract interface class LawyerDirectoryRepository {
  /// The whole list. The phone searches it, because only the phone knows where
  /// the citizen is.
  Future<LawyerDirectory> load(String userId);
}
