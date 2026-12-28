/// A number that helps with the law or in an emergency, checked with its
/// [source].
final class Helpline {
  const Helpline({
    required this.id,
    required this.nameEn,
    required this.nameUr,
    required this.phone,
    required this.area,
    required this.source,
    this.noteEn,
    this.noteUr,
  });

  final String id;
  final String nameEn;
  final String nameUr;
  final String phone;

  /// Where it answers, such as "Pakistan" or a province.
  final String area;
  final String source;

  /// What people should know before they call, such as when it is closed.
  final String? noteEn;
  final String? noteUr;

  String name({required bool ur}) => ur ? nameUr : nameEn;
  String? note({required bool ur}) => ur ? noteUr : noteEn;

  @override
  bool operator ==(Object other) =>
      other is Helpline &&
      other.id == id &&
      other.nameEn == nameEn &&
      other.nameUr == nameUr &&
      other.phone == phone &&
      other.area == area &&
      other.source == source &&
      other.noteEn == noteEn &&
      other.noteUr == noteUr;

  @override
  int get hashCode =>
      Object.hash(id, nameEn, nameUr, phone, area, source, noteEn, noteUr);
}

/// The numbers that come with the app, for a phone that never had internet.
/// The database starts with the same two. README.md names the sources.
const bundledHelplines = [
  Helpline(
    id: 'mohr',
    nameEn: 'Ministry of Human Rights',
    nameUr: 'وزارت انسانی حقوق',
    phone: '1099',
    area: 'Pakistan',
    source: 'https://www.mohr.gov.pk/Detail/YWRiYjU0NzktMGE2Zi00NDYyLTljNzktMTA2N2M2MjBlZWZl',
    noteEn: 'Free legal advice. Not open at night.',
    noteUr: 'مفت قانونی مشورہ۔ رات کو بند ہوتی ہے۔',
  ),
  Helpline(
    id: 'police',
    nameEn: 'Police emergency',
    nameUr: 'پولیس ایمرجنسی',
    phone: '15',
    area: 'Pakistan',
    source: 'https://www.islamabadpolice.gov.pk/initiatives/-mergency-elplines',
  ),
];

abstract interface class HelplineRepository {
  /// The last list this phone got, or null.
  Future<List<Helpline>?> onPhone();

  /// The list on the server, in the order it was made. It is kept on the phone.
  Future<List<Helpline>> load();
}
