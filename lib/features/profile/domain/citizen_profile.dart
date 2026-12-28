import '../../../core/places/cities.dart';
import '../../auth/domain/authentication_repository.dart';

/// A private, in-memory snapshot. The linked provider is for display only.
final class CitizenProfile {
  const CitizenProfile({
    this.displayName,
    this.city,
    this.phone,
    this.emergencyPhone,
    this.linkedProvider,
  });

  final String? displayName;
  final String? city;
  final String? phone;
  final String? emergencyPhone;
  final AuthenticationProvider? linkedProvider;

  static String? _optional(String input) {
    final value = input.trim();
    return value.isEmpty ? null : value;
  }

  CitizenProfile edited({
    required String displayName,
    required String city,
    required String phone,
    required String emergencyPhone,
  }) => CitizenProfile(
    displayName: _optional(displayName),
    city: _optional(cityToStore(city)),
    phone: _optional(phone),
    emergencyPhone: _optional(emergencyPhone),
    linkedProvider: linkedProvider,
  );

  /// This profile with another [city].
  CitizenProfile withCity(String city) => CitizenProfile(
    displayName: displayName,
    city: _optional(cityToStore(city)),
    phone: phone,
    emergencyPhone: emergencyPhone,
    linkedProvider: linkedProvider,
  );

  // PostgreSQL char_length counts Unicode code points, not UTF-16 code units.
  static bool validText(String? input) =>
      input == null ||
      (input.trim().runes.length <= 120 &&
          !input.contains(RegExp(r'[\x00-\x1f]')));

  static final _digit = RegExp(r'[0-9٠-٩۰-۹]');
  static final _number = RegExp(r'^\+?[0-9٠-٩۰-۹ ()-]+$');

  static bool validPhone(String? input) {
    final value = input?.trim() ?? '';
    return value.isEmpty ||
        (value.length <= 32 &&
            _number.hasMatch(value) &&
            _digit.allMatches(value).length >= 3);
  }

  /// "Ayesha Khan" as "Ayesha K.", for a place with little room. Only the
  /// first word of a name in Urdu: one Urdu letter alone reads as nothing.
  String? get shortName {
    final words = (displayName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return null;
    final last = String.fromCharCode(words.last.runes.first).toUpperCase();
    return words.length > 1 && RegExp('[A-Z]').hasMatch(last)
        ? '${words.first} $last.'
        : words.first;
  }

  bool get isValid =>
      validText(displayName) &&
      validText(city) &&
      validPhone(phone) &&
      validPhone(emergencyPhone);

  bool sameDetails(CitizenProfile other) =>
      displayName == other.displayName && city == other.city;

  bool sameContacts(CitizenProfile other) =>
      phone == other.phone && emergencyPhone == other.emergencyPhone;
}

enum ProfileFailure implements Exception {
  denied,
  offline,
  unavailable,

  /// The name was checked for a licence, so it stays as it is.
  nameLocked,
}

abstract interface class CitizenProfileRepository {
  Future<CitizenProfile> load(String userId);

  Future<void> updateDetails(
    String userId, {
    required String? displayName,
    required String? city,
  });

  Future<void> updateContacts(
    String userId, {
    required String? phone,
    required String? emergencyPhone,
  });
}
