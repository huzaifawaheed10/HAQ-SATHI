import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/places/distance.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/lawyer_directory.dart';

final lawyerDirectoryRepositoryProvider = Provider<LawyerDirectoryRepository>(
  (ref) => SupabaseLawyerDirectoryRepository(ref.watch(supabaseClientProvider)),
);

final lawyerPortfolioRepositoryProvider = Provider<LawyerPortfolioRepository>(
  (ref) => SupabaseLawyerDirectoryRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseLawyerDirectoryRepository
    implements LawyerDirectoryRepository, LawyerPortfolioRepository {
  const SupabaseLawyerDirectoryRepository(this.client);
  final SupabaseClient client;

  /// What a lawyer's card shows.
  static const _cardColumns =
      'user_id,display_name,city,experience_years,consultation_fee_paisa,'
      'accepts_pro_bono,is_listed,available,rating_count,rating_average,'
      'cases_handled,office_latitude,office_longitude,office_pin_shared_at,'
      'lawyer_practice_areas(practice_area_id,'
      'practice_areas(id,name_en,name_ur)),lawyer_languages(language_code),'
      'lawyer_courts(court_name)';

  Session _session(String owner) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    return session;
  }

  Future<T> _read<T>(String owner, PostgrestTransformBuilder<T> query) async {
    final session = _session(owner);
    final result = await query
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    _session(owner);
    return result;
  }

  /// The most rows one answer of the server holds.
  static const _answerSize = 1000;

  @override
  Future<LawyerDirectory> load(String userId) async {
    _session(userId);
    final (categories, lawyers) = await (
      _read(
        userId,
        client
            .from('practice_areas')
            .select('id,name_en,name_ur')
            .eq('is_active', true)
            .order('name_en', ascending: true),
      ),
      _lawyers(userId),
    ).wait;
    return LawyerDirectory(
      categories: List.unmodifiable(categories.map(_category)),
      lawyers: List.unmodifiable(lawyers),
    );
  }

  Future<List<DirectoryLawyer>> _lawyers(String userId) async {
    final all = <DirectoryLawyer>[];
    while (true) {
      final rows = await _read(
        userId,
        client
            .from('lawyer_public_profiles')
            .select(_cardColumns)
            .eq('is_listed', true)
            .neq('user_id', userId)
            .order('user_id', ascending: true)
            .range(all.length, all.length + _answerSize - 1),
      );
      all.addAll(rows.map((row) => _lawyer(row, userId)));
      if (rows.length < _answerSize) return all;
    }
  }

  @override
  Future<LawyerPortfolio?> loadPortfolio(String userId, String lawyerId) async {
    if (lawyerId.isEmpty || lawyerId == userId) return null;
    final rows = await _read(
      userId,
      client
          .from('lawyer_public_profiles')
          .select(
            '$_cardColumns,bio,education,case_highlights,office_address,office_hours',
          )
          .eq('user_id', lawyerId)
          .eq('is_listed', true)
          .limit(2),
    );
    if (rows.isEmpty) return null;
    if (rows.length != 1 || rows.single['user_id'] != lawyerId) {
      throw const FormatException('Invalid portfolio result');
    }
    final row = rows.single;
    return LawyerPortfolio(
      summary: _lawyer(row, userId),
      bio: row['bio'] as String?,
      education: row['education'] as String?,
      caseHighlights: row['case_highlights'] as String?,
      officeAddress: row['office_address'] as String?,
      officeHours: row['office_hours'] as String?,
    );
  }

  PracticeCategory _category(Map<String, dynamic> row) => PracticeCategory(
    id: row['id'] as int,
    nameEn: row['name_en'] as String,
    nameUr: row['name_ur'] as String,
  );

  DirectoryLawyer _lawyer(Map<String, dynamic> row, String owner) {
    final id = row['user_id'] as String;
    if (id.isEmpty || id == owner || row['is_listed'] != true) {
      throw const FormatException('Invalid directory row');
    }
    final categories = <PracticeCategory>[];
    for (final link in row['lawyer_practice_areas'] as List) {
      final category = (link as Map<String, dynamic>)['practice_areas'];
      // Inactive categories are filtered by the category table's RLS.
      if (category != null) {
        categories.add(_category(category as Map<String, dynamic>));
      }
    }
    categories.sort((a, b) => a.nameEn.compareTo(b.nameEn));
    final experience = row['experience_years'] as int;
    final fee = row['consultation_fee_paisa'] as int;
    final ratings = row['rating_count'] as int;
    final average = (row['rating_average'] as num?)?.toDouble();
    if (experience < 0 ||
        fee < 0 ||
        ratings < 0 ||
        (ratings == 0) != (average == null) ||
        (average != null && (average < 1 || average > 5))) {
      throw const FormatException('Invalid directory values');
    }
    return DirectoryLawyer(
      id: id,
      name: row['display_name'] as String?,
      city: row['city'] as String?,
      experienceYears: experience,
      feePaisa: fee,
      proBono: row['accepts_pro_bono'] as bool,
      available: row['available'] as bool,
      ratingCount: ratings,
      ratingAverage: average,
      casesHandled: row['cases_handled'] as int,
      officePin: _pin(row),
      courts: List.unmodifiable(
        (row['lawyer_courts'] as List).map(
          (court) => (court as Map<String, dynamic>)['court_name'] as String,
        ),
      ),
      categories: List.unmodifiable(categories),
      languages: List.unmodifiable(
        (row['lawyer_languages'] as List).map(
          (link) => (link as Map<String, dynamic>)['language_code'] as String,
        ),
      ),
    );
  }

  /// Null unless the lawyer shares the pin and it is on the map.
  MapPoint? _pin(Map<String, dynamic> row) {
    final latitude = row['office_latitude'];
    final longitude = row['office_longitude'];
    final sharedAt = row['office_pin_shared_at'];
    if (latitude is! num ||
        longitude is! num ||
        latitude.abs() > 90 ||
        longitude.abs() > 180 ||
        sharedAt is! String ||
        DateTime.tryParse(sharedAt) == null) {
      return null;
    }
    return (latitude: latitude.toDouble(), longitude: longitude.toDouble());
  }
}
