/// Owner-only profile fields. Credentials are returned by the server as read-only.
final class LawyerProfile {
  const LawyerProfile({
    required this.displayName,
    required this.verifiedLicense,
    required this.barCouncil,
    required this.available,
    required this.acceptsProBono,
    required this.experienceYears,
    required this.consultationFeePaisa,
    required this.city,
    required this.bio,
    required this.officeAddress,
    required this.officeHours,
    required this.phone,
    required this.emergencyPhone,
    required this.officePinSharedAt,
    required this.languages,
    required this.courts,
    required this.practiceAreaIds,
    required this.practiceAreas,
    required this.education,
    required this.caseHighlights,
    this.casesHandled = 0,
  });

  final String? displayName;
  final String verifiedLicense;
  final String barCouncil;
  final bool available;
  final bool acceptsProBono;
  final int experienceYears;
  final int consultationFeePaisa;
  final String? city;
  final String? bio;
  final String? officeAddress;
  final String? officeHours;
  final String? phone;
  final String? emergencyPhone;

  /// When the office location was last shared, as the server says it, or null
  /// while it is not shared.
  final String? officePinSharedAt;
  bool get hasOfficePin => officePinSharedAt != null;

  final List<String> languages;
  final List<String> courts;
  final List<int> practiceAreaIds;

  /// Every practice area there is to choose from.
  final List<LawyerPracticeArea> practiceAreas;

  /// Those that this lawyer has chosen.
  Iterable<LawyerPracticeArea> get chosenPracticeAreas =>
      practiceAreas.where((area) => practiceAreaIds.contains(area.id));

  final String? education;
  final String? caseHighlights;

  /// The cases that the lawyer keeps in HaqSathi.
  final int casesHandled;
}

final class LawyerPracticeArea {
  const LawyerPracticeArea(this.id, this.english, this.urdu);
  final int id;
  final String english;
  final String urdu;
}

abstract interface class LawyerProfileRepository {
  Future<LawyerProfile> load(String owner);
  Future<void> updateProfile(
    String owner, {
    required String? city,
    required String? bio,
    required String? officeAddress,
    required String? officeHours,
    required int experienceYears,
    required int consultationFeePaisa,
    required bool available,
    required bool acceptsProBono,
    required String? education,
    required String? caseHighlights,
  });
  Future<void> updateContacts(
    String owner, {
    required String? phone,
    required String? emergencyPhone,
  });
  Future<void> setOfficePin(
    String owner, {
    required bool share,
    double? latitude,
    double? longitude,
  });
  Future<void> updateRelationships(
    String owner, {
    required LawyerProfile original,
    required List<String> languages,
    required List<String> courts,
    required List<int> practiceAreaIds,
  });
}
