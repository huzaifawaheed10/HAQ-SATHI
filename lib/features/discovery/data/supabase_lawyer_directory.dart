import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/lawyer.dart';

const lawyerColumns =
    'user_id, display_name, bio, city, experience_years, '
    'consultation_fee_paisa, available, accepts_pro_bono, education, '
    'office_address, office_hours, office_latitude, office_longitude, '
    'case_highlights, '
    'lawyer_practice_areas(practice_areas(id, name_en, name_ur)), '
    'lawyer_languages(language_code), lawyer_courts(court_name)';

final class SupabaseLawyerDirectory implements LawyerDirectory {
  const SupabaseLawyerDirectory(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PracticeArea>> practiceAreas() => guardRemote(() async {
    final rows = await _client
        .from('practice_areas')
        .select('id, name_en, name_ur')
        .order('id');
    return [for (final row in rows) parsePracticeArea(row)];
  });

  @override
  Future<List<Lawyer>> listed() => guardRemote(() async {
    final rows = await _client
        .from('lawyer_public_profiles')
        .select(lawyerColumns)
        .eq('is_listed', true)
        .order('user_id')
        .limit(500);
    return [for (final row in rows) parseLawyer(row)];
  });

  @override
  Future<void> report(
    String reporterId,
    String lawyerId,
    String reason,
    String? details,
  ) => guardRemote(
    () => _client.from('reports').insert({
      'reporter_id': reporterId,
      'lawyer_id': lawyerId,
      'reason': reason,
      'details': details,
    }),
  );
}

PracticeArea parsePracticeArea(Map<String, dynamic> row) => PracticeArea(
  id: row['id'] as int,
  nameEn: row['name_en'] as String,
  nameUr: row['name_ur'] as String,
);

Lawyer parseLawyer(Map<String, dynamic> row) {
  List<Map<String, dynamic>> related(String key) =>
      (row[key] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
  return Lawyer(
    id: row['user_id'] as String,
    name: row['display_name'] as String? ?? '',
    city: row['city'] as String? ?? '',
    experienceYears: row['experience_years'] as int,
    feePaisa: row['consultation_fee_paisa'] as int,
    available: row['available'] as bool,
    takesFreeCases: row['accepts_pro_bono'] as bool,
    bio: row['bio'] as String?,
    education: row['education'] as String?,
    officeAddress: row['office_address'] as String?,
    officeHours: row['office_hours'] as String?,
    caseHighlights: row['case_highlights'] as String?,
    latitude: (row['office_latitude'] as num?)?.toDouble(),
    longitude: (row['office_longitude'] as num?)?.toDouble(),
    areas: [
      for (final link in related('lawyer_practice_areas'))
        if (link['practice_areas'] case final Map<String, dynamic> area)
          parsePracticeArea(area),
    ],
    languages: [
      for (final item in related('lawyer_languages'))
        item['language_code'] as String,
    ],
    courts: [
      for (final item in related('lawyer_courts')) item['court_name'] as String,
    ],
  );
}
