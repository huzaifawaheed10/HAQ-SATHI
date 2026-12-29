import 'dart:typed_data';

import '../../lawyer_profile/domain/lawyer_profile.dart';

enum ApplicationStatus { pending, rejected }

final class LawyerApplication {
  const LawyerApplication({
    required this.status,
    required this.license,
    required this.barCouncil,
    this.education,
    this.practiceAreaId,
    this.barCardPath,
    this.rejectionReason,
    this.submittedAt,
    this.reviewedAt,
  });
  final ApplicationStatus status;
  final String license;
  final String barCouncil;
  final String? education;
  final int? practiceAreaId;

  /// The photo of the bar card in the private storage.
  final String? barCardPath;
  final String? rejectionReason;

  /// When the current application was submitted, as the server recorded it.
  final DateTime? submittedAt;

  /// When an administrator reviewed it, as the server recorded it. The server
  /// sends none while the application is pending.
  final DateTime? reviewedAt;
}

bool validApplicationField(String value, int maximum) {
  final trimmed = value.trim();
  return trimmed.isNotEmpty &&
      trimmed.runes.length <= maximum &&
      !trimmed.contains(RegExp(r'[\x00-\x1f]'));
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// The server refuses an application without a name by the same rule.
bool validFullName(String value) =>
    validApplicationField(value, 120) && value.contains(_letter);

/// What the profile already knows, and the areas to choose from.
typedef Applicant = ({
  String? name,
  String? city,
  List<LawyerPracticeArea> areas,
});

/// What an applicant enters.
final class ApplicationEntries {
  ApplicationEntries({
    required String fullName,
    required String city,
    required String license,
    required String barCouncil,
    required this.practiceAreaId,
    required String education,
    this.barCardPath,
    this.photo,
  }) : fullName = fullName.trim(),
       city = city.trim(),
       license = license.trim(),
       barCouncil = barCouncil.trim(),
       education = education.trim();

  final String fullName;
  final String city;
  final String license;
  final String barCouncil;
  final int? practiceAreaId;
  final String education;

  /// The photo that was sent before and stays.
  final String? barCardPath;

  /// A new photo of the bar card. It takes the place of the one before.
  final Uint8List? photo;

  /// By the rules of the server. The photo is the applicant's choice.
  bool get complete =>
      validFullName(fullName) &&
      validApplicationField(city, 120) &&
      validApplicationField(license, 120) &&
      validApplicationField(barCouncil, 160) &&
      practiceAreaId != null &&
      validApplicationField(education, 300);
}

/// The photo did not arrive, so nothing was sent.
final class BarCardNotSent implements Exception {
  const BarCardNotSent();
}

abstract interface class LawyerApplicationRepository {
  Future<LawyerApplication?> load(String userId);
  Future<Applicant> applicant(String userId);

  /// Saves everything together, or nothing. [before] is the photo that the
  /// last application named. Throws [BarCardNotSent].
  Future<void> submit(
    String userId,
    ApplicationEntries entries, {
    String? before,
  });
}
