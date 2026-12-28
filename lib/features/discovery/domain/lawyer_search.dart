import '../../../core/places/cities.dart';
import '../../../core/places/distance.dart';
import 'lawyer_directory.dart';

/// The choices of the filter page.
const distanceChoices = [5, 10, 25];
const ratingChoices = [4.0, 4.5];

/// What a citizen filters the lawyers by. It says nothing about the citizen,
/// so the last ones can be kept on the phone.
final class LawyerFilters {
  const LawyerFilters({
    this.categoryId,
    this.maximumFeePaisa,
    this.experienceMask = 0,
    this.languageMask = 0,
    this.minimumRating,
    this.maximumKm,
    this.freeOnly = false,
    this.availableOnly = true,
  });

  /// Throws a [FormatException] for anything that cannot be chosen.
  factory LawyerFilters.fromJson(Object? json) {
    final filters = switch (json) {
      {
        'category': final int? category,
        'fee': final int? fee,
        'experience': final int experience,
        'languages': final int languages,
        'rating': final num? rating,
        'km': final int? km,
        'free': final bool free,
        'available': final bool available,
      } =>
        LawyerFilters(
          categoryId: category,
          maximumFeePaisa: fee,
          experienceMask: experience,
          languageMask: languages,
          minimumRating: rating?.toDouble(),
          maximumKm: km,
          freeOnly: free,
          availableOnly: available,
        ),
      _ => throw const FormatException('Invalid filters'),
    };
    bool fits(int mask, List<Enum> all) => mask >= 0 && mask < 1 << all.length;
    if (!fits(filters.experienceMask, ExperienceRange.values) ||
        !fits(filters.languageMask, DirectoryLanguage.values) ||
        (filters.maximumFeePaisa ?? 0) < 0 ||
        ![null, ...distanceChoices].contains(filters.maximumKm) ||
        ![null, ...ratingChoices].contains(filters.minimumRating)) {
      throw const FormatException('Invalid filters');
    }
    return filters;
  }

  final int? categoryId;
  final int? maximumFeePaisa;

  /// One bit for each [ExperienceRange]. None is the same as all.
  final int experienceMask;

  /// One bit for each [DirectoryLanguage]. None is the same as all.
  final int languageMask;
  final double? minimumRating;

  /// Counts only while the place of the citizen is known.
  final int? maximumKm;
  final bool freeOnly;
  final bool availableOnly;

  bool get isEmpty => this == const LawyerFilters();

  Map<String, Object?> toJson() => {
    'category': categoryId,
    'fee': maximumFeePaisa,
    'experience': experienceMask,
    'languages': languageMask,
    'rating': minimumRating,
    'km': maximumKm,
    'free': freeOnly,
    'available': availableOnly,
  };

  LawyerFilters copyWith({
    int? Function()? categoryId,
    int? Function()? maximumFeePaisa,
    int? experienceMask,
    int? languageMask,
    double? Function()? minimumRating,
    int? Function()? maximumKm,
    bool? freeOnly,
    bool? availableOnly,
  }) => LawyerFilters(
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    maximumFeePaisa: maximumFeePaisa == null
        ? this.maximumFeePaisa
        : maximumFeePaisa(),
    experienceMask: experienceMask ?? this.experienceMask,
    languageMask: languageMask ?? this.languageMask,
    minimumRating: minimumRating == null ? this.minimumRating : minimumRating(),
    maximumKm: maximumKm == null ? this.maximumKm : maximumKm(),
    freeOnly: freeOnly ?? this.freeOnly,
    availableOnly: availableOnly ?? this.availableOnly,
  );

  bool _keeps(DirectoryLawyer lawyer) {
    if (availableOnly && !lawyer.available) return false;
    if (freeOnly && !lawyer.proBono) return false;
    if (maximumFeePaisa case final fee? when lawyer.feePaisa > fee) {
      return false;
    }
    if (minimumRating case final rating?
        when (lawyer.ratingAverage ?? 0) < rating) {
      return false;
    }
    if (categoryId != null &&
        !lawyer.categories.any((area) => area.id == categoryId)) {
      return false;
    }
    if (languageMask != 0 &&
        !DirectoryLanguage.values.any(
          (language) =>
              languageMask & language.bit != 0 &&
              lawyer.languages.contains(language.code),
        )) {
      return false;
    }
    return experienceMask == 0 ||
        ExperienceRange.values.any(
          (range) =>
              experienceMask & range.bit != 0 &&
              lawyer.experienceYears >= range.minimum &&
              lawyer.experienceYears <= (range.maximum ?? 1000),
        );
  }

  @override
  bool operator ==(Object other) =>
      other is LawyerFilters && '${other.toJson()}' == '${toJson()}';

  @override
  int get hashCode => '${toJson()}'.hashCode;
}

/// A lawyer and how far away they are. Without an office on the map the way
/// counts to the centre of their city, and [fromOffice] is false.
typedef FoundLawyer = ({
  DirectoryLawyer lawyer,
  double? kilometres,
  bool fromOffice,
});

/// The [lawyers] that [filters] keep. With a place to count [from], the nearest
/// comes first. Without one, those of [city] do. Then the order is by name.
List<FoundLawyer> searchLawyers(
  Iterable<DirectoryLawyer> lawyers,
  LawyerFilters filters, {
  String name = '',
  MapPoint? from,
  String city = '',
}) {
  final wanted = name.trim().toLowerCase();
  final found = <FoundLawyer>[];
  for (final lawyer in lawyers) {
    if (!filters._keeps(lawyer)) continue;
    if (!(lawyer.name ?? '').toLowerCase().contains(wanted)) continue;
    final centre = cityNamed(lawyer.city);
    final to =
        lawyer.officePin ??
        (centre == null ? null : (latitude: centre.lat, longitude: centre.lng));
    final kilometres = from == null || to == null
        ? null
        : kilometresBetween(from, to);
    if (from != null) {
      if (filters.maximumKm case final limit?
          when kilometres == null || kilometres > limit) {
        continue;
      }
    }
    found.add((
      lawyer: lawyer,
      kilometres: kilometres,
      fromOffice: lawyer.officePin != null,
    ));
  }
  int group(FoundLawyer one) {
    if (from != null || city.isEmpty) return 0;
    if ((one.lawyer.city?.trim() ?? '').isEmpty) return 2;
    return sameCity(one.lawyer.city, city) ? 0 : 1;
  }

  return found..sort((a, b) {
    for (final difference in [
      (a.kilometres ?? double.infinity).compareTo(
        b.kilometres ?? double.infinity,
      ),
      group(a) - group(b),
      _byName(a.lawyer, b.lawyer),
    ]) {
      if (difference != 0) return difference;
    }
    return a.lawyer.id.compareTo(b.lawyer.id);
  });
}

/// Those who take requests, the best rating first and then the most
/// experience. A lawyer without ratings comes after those with some.
List<DirectoryLawyer> topLawyers(
  Iterable<DirectoryLawyer> lawyers, {
  int limit = 5,
}) {
  final all = lawyers.where((lawyer) => lawyer.available).toList()
    ..sort((a, b) {
      for (final difference in [
        (b.ratingAverage ?? 0).compareTo(a.ratingAverage ?? 0),
        b.experienceYears - a.experienceYears,
        _byName(a, b),
      ]) {
        if (difference != 0) return difference;
      }
      return a.id.compareTo(b.id);
    });
  return all.take(limit).toList();
}

/// A lawyer without a name comes last.
int _byName(DirectoryLawyer a, DirectoryLawyer b) {
  final (one, other) = (
    a.name?.trim().toLowerCase() ?? '',
    b.name?.trim().toLowerCase() ?? '',
  );
  if (one.isEmpty != other.isEmpty) return one.isEmpty ? 1 : -1;
  return one.compareTo(other);
}
