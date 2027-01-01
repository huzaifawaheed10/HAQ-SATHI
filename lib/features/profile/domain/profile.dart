import '../../discovery/domain/lawyer.dart';

typedef Contacts = ({String? phone, String? emergencyPhone});
typedef BasicProfile = ({String name, String? city});

final class LawyerApplication {
  const LawyerApplication({
    required this.submittedLicense,
    required this.barCouncil,
    this.verifiedLicense,
    this.rejectionReason,
    this.suspensionReason,
  });

  final String submittedLicense;
  final String barCouncil;
  final String? verifiedLicense;
  final String? rejectionReason;
  final String? suspensionReason;
}

final class LawyerProfileEdit {
  const LawyerProfileEdit({
    required this.city,
    required this.experienceYears,
    required this.feePaisa,
    required this.areaIds,
    required this.languages,
    required this.courts,
    required this.bio,
    required this.education,
    required this.officeAddress,
    required this.officeHours,
    required this.caseHighlights,
  });

  final String? city;
  final int experienceYears;
  final int feePaisa;
  final Set<int> areaIds;
  final Set<String> languages;
  final Set<String> courts;
  final String? bio;
  final String? education;
  final String? officeAddress;
  final String? officeHours;
  final String? caseHighlights;
}

abstract interface class ProfileRepository {
  Future<BasicProfile> basic(String userId);
  Future<void> saveBasic(String userId, {required String name, String? city});
  Future<Contacts> contacts();
  Future<void> saveContacts({String? phone, String? emergencyPhone});

  Future<LawyerApplication?> application();
  Future<void> apply({required String license, required String barCouncil});

  /// The signed-in person's own draft or published lawyer profile.
  Future<Lawyer?> lawyer(String userId);
  Future<void> saveLawyer(Lawyer current, LawyerProfileEdit edit);
  Future<void> setAvailability(
    String userId, {
    required bool available,
    required bool takesFreeCases,
  });

  /// Null removes the published office pin.
  Future<void> setOfficePin(({double latitude, double longitude})? pin);
}
