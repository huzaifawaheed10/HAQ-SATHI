import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/places/cities.dart';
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

  static const _summaryColumns =
      'user_id,display_name,city,experience_years,consultation_fee_paisa,accepts_pro_bono,is_listed,available';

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

  @override
  Future<DirectoryPage> search(
    String userId,
    DirectoryQuery query, {
    String? homeCity,
  }) async {
    if (query.experienceMask < 0 ||
        query.experienceMask >= (1 << ExperienceRange.values.length) ||
        query.languageMask < 0 ||
        query.languageMask >= (1 << DirectoryLanguage.values.length)) {
      throw ArgumentError('Invalid directory filter');
    }
    final categoryRows = await _read(
      userId,
      client
          .from('practice_areas')
          .select('id,name_en,name_ur')
          .eq('is_active', true)
          .order('name_en', ascending: true),
    );
    final categories = List<PracticeCategory>.unmodifiable(
      categoryRows.map(_category),
    );
    final List<Map<String, dynamic>> rows;
    final bool hasMore;
    if (homeCity == null || homeCity.trim().isEmpty || query.city.isNotEmpty) {
      final found = await _read(
        userId,
        _byName(_matching(userId, query, _cardColumns(query)))
            .range(query.offset, query.offset + directoryPageSize),
      );
      rows = found.take(directoryPageSize).toList();
      hasMore = found.length > directoryPageSize;
    } else {
      // The server cannot put one city first, so the order is worked out here
      // from a short list of every match. Only the shown page is read in full.
      final ids = homeCityFirst(await _cities(userId, query), homeCity);
      final shown = ids.skip(query.offset).take(directoryPageSize).toList();
      final found = shown.isEmpty
          ? const <Map<String, dynamic>>[]
          : await _read(
              userId,
              client
                  .from('lawyer_public_profiles')
                  .select(_cardColumns(initialDirectoryQuery))
                  .eq('is_listed', true)
                  .eq('available', true)
                  .inFilter('user_id', shown),
            );
      final byId = {for (final row in found) row['user_id']: row};
      rows = [for (final id in shown) ?byId[id]];
      hasMore = ids.length > query.offset + directoryPageSize;
    }
    return DirectoryPage(
      lawyers: List.unmodifiable(rows.map((row) => _lawyer(row, userId))),
      categories: categories,
      hasMore: hasMore,
    );
  }

  /// A filter on a practice area needs an inner join with its table.
  static String _areas(DirectoryQuery query) => query.categoryId == null
      ? 'lawyer_practice_areas'
      : 'lawyer_practice_areas!inner';

  /// What a lawyer's card shows.
  static String _cardColumns(DirectoryQuery query) =>
      '$_summaryColumns,${_areas(query)}(practice_area_id,practice_areas(id,name_en,name_ur)),lawyer_languages(language_code)';

  /// The most rows one answer of the server holds.
  static const _answerSize = 1000;

  /// The city of every lawyer that matches [query], in the order of names.
  Future<List<({String id, String? city})>> _cities(
    String userId,
    DirectoryQuery query,
  ) async {
    final all = <({String id, String? city})>[];
    while (true) {
      final rows = await _read(
        userId,
        _byName(
          _matching(
            userId,
            query,
            'user_id,city,${_areas(query)}(practice_area_id)',
          ),
        ).range(all.length, all.length + _answerSize - 1),
      );
      for (final row in rows) {
        all.add((id: row['user_id'] as String, city: row['city'] as String?));
      }
      if (rows.length < _answerSize) return all;
    }
  }

  PostgrestTransformBuilder<List<Map<String, dynamic>>> _byName(
    PostgrestFilterBuilder<List<Map<String, dynamic>>> request,
  ) => request
      .order('display_name', ascending: true)
      .order('user_id', ascending: true);

  /// The listed, available lawyers that match [query], with [columns] of each.
  PostgrestFilterBuilder<List<Map<String, dynamic>>> _matching(
    String userId,
    DirectoryQuery query,
    String columns,
  ) {
    // A join of its own, because the card shows all languages of a lawyer.
    final languageMatch = query.languageMask == 0
        ? ''
        : ',language_match:lawyer_languages!inner(language_code)';
    var request = client
        .from('lawyer_public_profiles')
        .select('$columns$languageMatch')
        .eq('is_listed', true)
        .eq('available', true)
        .neq('user_id', userId);
    // Separate filter parameters avoid raw OR/filter expressions.
    if (query.name.isNotEmpty) {
      request = request.ilike('display_name', '%${_literal(query.name)}%');
    }
    if (query.city.isNotEmpty) {
      // Older profiles can hold the Urdu name of a city that is in the list.
      request = switch (cityNamed(query.city)) {
        null => request.ilike('city', _literal(query.city)),
        final city => request.ilikeAnyOf('city', [city.en, city.ur]),
      };
    }
    if (query.categoryId case final id?) {
      request = request.eq('lawyer_practice_areas.practice_area_id', id);
    }
    if (query.maximumFeePaisa case final fee?) {
      request = request.lte('consultation_fee_paisa', fee);
    }
    if (query.freeOnly) {
      request = request.eq('accepts_pro_bono', true);
    }
    if (query.experienceMask != 0) {
      final ranges = ExperienceRange.values.where(
        (range) => query.experienceMask & range.bit != 0,
      );
      request = request.or(
        ranges
            .map(
              (range) => range.maximum == null
                  ? 'experience_years.gte.${range.minimum}'
                  : 'and(experience_years.gte.${range.minimum},experience_years.lte.${range.maximum})',
            )
            .join(','),
      );
    }
    if (query.languageMask != 0) {
      final codes = DirectoryLanguage.values
          .where((language) => query.languageMask & language.bit != 0)
          .map((language) => language.code)
          .toList();
      request = request.inFilter('language_match.language_code', codes);
    }
    return request;
  }

  @override
  Future<LawyerPortfolio?> loadPortfolio(String userId, String lawyerId) async {
    if (lawyerId.isEmpty || lawyerId == userId) return null;
    final rows = await _read(
      userId,
      client
          .from('lawyer_public_profiles')
          .select(
            '$_summaryColumns,bio,education,case_highlights,office_address,office_hours,office_latitude,office_longitude,office_pin_shared_at,lawyer_practice_areas(practice_area_id,practice_areas(id,name_en,name_ur)),lawyer_languages(language_code),lawyer_courts(court_name)',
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
    final latitude = row['office_latitude'];
    final longitude = row['office_longitude'];
    final sharedAt = row['office_pin_shared_at'];
    final pin =
        latitude is num &&
            longitude is num &&
            sharedAt is String &&
            DateTime.tryParse(sharedAt) != null
        ? (latitude: latitude.toDouble(), longitude: longitude.toDouble())
        : null;
    return LawyerPortfolio(
      summary: _lawyer(row, userId, requireAvailable: false),
      bio: row['bio'] as String?,
      education: row['education'] as String?,
      caseHighlights: row['case_highlights'] as String?,
      officeAddress: row['office_address'] as String?,
      officeHours: row['office_hours'] as String?,
      officePin: pin,
      courts: List.unmodifiable(
        (row['lawyer_courts'] as List).map(
          (court) => (court as Map<String, dynamic>)['court_name'] as String,
        ),
      ),
    );
  }

  String _literal(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_')
      .replaceAll('*', r'\*');

  PracticeCategory _category(Map<String, dynamic> row) => PracticeCategory(
    id: row['id'] as int,
    nameEn: row['name_en'] as String,
    nameUr: row['name_ur'] as String,
  );

  DirectoryLawyer _lawyer(
    Map<String, dynamic> row,
    String owner, {
    bool requireAvailable = true,
  }) {
    final id = row['user_id'] as String;
    if (id.isEmpty ||
        id == owner ||
        row['is_listed'] != true ||
        (requireAvailable && row['available'] != true)) {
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
    if (experience < 0 || fee < 0) {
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
      categories: List.unmodifiable(categories),
      languages: List.unmodifiable(
        (row['lawyer_languages'] as List).map(
          (link) => (link as Map<String, dynamic>)['language_code'] as String,
        ),
      ),
    );
  }
}
