import 'dart:async';

import 'package:haqsathi/core/places/distance.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';

const criminal = PracticeCategory(id: 1, nameEn: 'Criminal', nameUr: 'فوجداری');
const family = PracticeCategory(id: 3, nameEn: 'Family', nameUr: 'خاندانی');
const property = PracticeCategory(id: 4, nameEn: 'Property', nameUr: 'جائیداد');
const labour = PracticeCategory(id: 6, nameEn: 'Labour', nameUr: 'مزدوری');
const cyber = PracticeCategory(
  id: 8,
  nameEn: 'Cybercrime',
  nameUr: 'سائبر جرائم',
);
const humanRights = PracticeCategory(
  id: 9,
  nameEn: 'Constitutional and human rights',
  nameUr: 'آئینی اور انسانی حقوق',
);
const tax = PracticeCategory(id: 11, nameEn: 'Tax', nameUr: 'ٹیکس');

DirectoryLawyer fakeLawyer(
  String id, {
  String? name,
  String? city = 'Peshawar',
  int years = 8,
  int fee = 100000,
  bool free = false,
  bool available = true,
  double? rating,
  int ratings = 0,
  int cases = 0,
  MapPoint? pin,
  List<PracticeCategory> categories = const [criminal],
  List<String> languages = const ['ur', 'ps'],
  List<String> courts = const ['High Court'],
}) => DirectoryLawyer(
  id: id,
  name: name ?? 'Adv. $id',
  city: city,
  experienceYears: years,
  feePaisa: fee,
  proBono: free,
  available: available,
  categories: categories,
  languages: languages,
  courts: courts,
  ratingAverage: rating,
  ratingCount: ratings,
  casesHandled: cases,
  officePin: pin,
);

final class FakeDirectory
    implements LawyerDirectoryRepository, LawyerPortfolioRepository {
  FakeDirectory([List<DirectoryLawyer>? lawyers])
    : lawyers = lawyers ?? [fakeLawyer('One')];

  List<DirectoryLawyer> lawyers;
  List<PracticeCategory> categories = const [
    humanRights,
    criminal,
    cyber,
    family,
    labour,
    property,
    tax,
  ];
  Object? error;
  Completer<LawyerDirectory>? delayed;
  final owners = <String>[];

  /// What the page of a lawyer shows besides the card.
  LawyerPortfolio Function(DirectoryLawyer lawyer) portfolio = (lawyer) =>
      LawyerPortfolio(summary: lawyer);
  Object? portfolioError;
  final portfolios = <String>[];

  @override
  Future<LawyerDirectory> load(String userId) async {
    owners.add(userId);
    if (error case final error?) throw error;
    if (delayed case final delayed?) return delayed.future;
    return LawyerDirectory(lawyers: lawyers, categories: categories);
  }

  @override
  Future<LawyerPortfolio?> loadPortfolio(String userId, String lawyerId) async {
    portfolios.add(lawyerId);
    if (portfolioError case final error?) throw error;
    for (final lawyer in lawyers) {
      if (lawyer.id == lawyerId) return portfolio(lawyer);
    }
    return null;
  }
}
