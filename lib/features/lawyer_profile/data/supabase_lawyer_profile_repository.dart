import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/lawyer_profile.dart';

final lawyerProfileRepositoryProvider = Provider<LawyerProfileRepository>(
  (ref) => SupabaseLawyerProfileRepository(ref.watch(supabaseClientProvider)),
);

final class SupabaseLawyerProfileRepository implements LawyerProfileRepository {
  const SupabaseLawyerProfileRepository(this.client);
  final SupabaseClient client;

  Session _session(String owner) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    return session;
  }

  Future<T> _request<T>(
    String owner,
    PostgrestTransformBuilder<T> query,
  ) async {
    final session = _session(owner);
    final result = await query
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    _session(owner);
    return result;
  }

  @override
  Future<LawyerProfile> load(String owner) async {
    final row = await _request(
      owner,
      client
          .from('lawyer_public_profiles')
          .select(
            'user_id,display_name,available,accepts_pro_bono,experience_years,consultation_fee_paisa,city,bio,office_address,office_hours,office_pin_shared_at,education,case_highlights,cases_handled',
          )
          .eq('user_id', owner)
          .maybeSingle(),
    );
    final credentials = await _request(
      owner,
      client
          .rpc<dynamic>(
            'get_my_lawyer_application',
            params: const {},
            get: true,
          )
          .limit(2),
    );
    final contacts = await _request(
      owner,
      client
          .rpc<dynamic>('get_my_contacts', params: const {}, get: true)
          .limit(2),
    );
    final languageRows = await _request(
      owner,
      client
          .from('lawyer_languages')
          .select('language_code')
          .eq('lawyer_user_id', owner),
    );
    final courtRows = await _request(
      owner,
      client
          .from('lawyer_courts')
          .select('court_name')
          .eq('lawyer_user_id', owner),
    );
    final areaRows = await _request(
      owner,
      client
          .from('lawyer_practice_areas')
          .select('practice_area_id')
          .eq('lawyer_user_id', owner),
    );
    final catalog = await _request(
      owner,
      client
          .from('practice_areas')
          .select('id,name_en,name_ur')
          .eq('is_active', true)
          .order('name_en', ascending: true),
    );
    if (row == null ||
        row['user_id'] != owner ||
        credentials is! List ||
        credentials.length != 1 ||
        credentials.single is! Map<String, dynamic> ||
        contacts is! List ||
        contacts.length != 1 ||
        contacts.single is! Map<String, dynamic>) {
      throw const FormatException('Invalid profile response');
    }
    final credential = credentials.single as Map<String, dynamic>;
    final license = credential['verified_license'];
    final council = credential['bar_council'];
    final name = row['display_name'];
    final available = row['available'];
    final proBono = row['accepts_pro_bono'];
    final years = row['experience_years'];
    final fee = row['consultation_fee_paisa'];
    final contact = contacts.single as Map<String, dynamic>;
    final phone = contact['phone'];
    final emergency = contact['emergency_phone'];
    final city = row['city'];
    final bio = row['bio'];
    final address = row['office_address'];
    final hours = row['office_hours'];
    final pin = row['office_pin_shared_at'];
    final education = row['education'];
    final highlights = row['case_highlights'];
    final cases = row['cases_handled'];
    if (credential['status'] != 'verified' ||
        license is! String ||
        license.trim().isEmpty ||
        council is! String ||
        council.trim().isEmpty ||
        name is! String? ||
        available is! bool ||
        proBono is! bool ||
        years is! int ||
        years < 0 ||
        fee is! int ||
        fee < 0 ||
        phone is! String? ||
        emergency is! String? ||
        city is! String? ||
        bio is! String? ||
        address is! String? ||
        hours is! String? ||
        pin is! String? ||
        education is! String? ||
        highlights is! String? ||
        cases is! int) {
      throw const FormatException('Invalid verified profile');
    }
    return LawyerProfile(
      displayName: name,
      verifiedLicense: license,
      barCouncil: council,
      available: available,
      acceptsProBono: proBono,
      experienceYears: years,
      consultationFeePaisa: fee,
      city: city,
      bio: bio,
      officeAddress: address,
      officeHours: hours,
      phone: phone,
      emergencyPhone: emergency,
      officePinSharedAt: pin,
      education: education,
      caseHighlights: highlights,
      casesHandled: cases,
      languages: languageRows
          .map((r) => r['language_code'] as String)
          .toList(growable: false),
      courts: courtRows
          .map((r) => r['court_name'] as String)
          .toList(growable: false),
      practiceAreaIds: areaRows
          .map((r) => r['practice_area_id'] as int)
          .toList(growable: false),
      practiceAreas: catalog
          .map(
            (r) => LawyerPracticeArea(
              r['id'] as int,
              r['name_en'] as String,
              r['name_ur'] as String,
            ),
          )
          .toList(growable: false),
    );
  }

  @override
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
  }) async {
    if (experienceYears < 0 || consultationFeePaisa < 0) {
      throw const FormatException('Invalid values');
    }
    final row = await _request(
      owner,
      client
          .from('lawyer_public_profiles')
          .update({
            'city': city,
            'bio': bio,
            'office_address': officeAddress,
            'office_hours': officeHours,
            'experience_years': experienceYears,
            'consultation_fee_paisa': consultationFeePaisa,
            'available': available,
            'accepts_pro_bono': acceptsProBono,
            'education': education,
            'case_highlights': caseHighlights,
          })
          .eq('user_id', owner)
          .select('user_id')
          .maybeSingle(),
    );
    if (row == null || row['user_id'] != owner) {
      throw StateError('Update unconfirmed');
    }
  }

  @override
  Future<void> updateRelationships(
    String owner, {
    required LawyerProfile original,
    required List<String> languages,
    required List<String> courts,
    required List<int> practiceAreaIds,
  }) async {
    // Each row operation is independently committed; a failure must be reported
    // as unconfirmed and the caller must reload instead of assuming atomicity.
    Future<void> change(
      String table,
      String column,
      Object value,
      bool add,
    ) async {
      if (add) {
        final rows = await _request(
          owner,
          client
              .from(table)
              .insert({'lawyer_user_id': owner, column: value})
              .select(column),
        );
        if (rows.length != 1 || rows.single[column] != value) {
          throw StateError('Insert unconfirmed');
        }
      } else {
        final rows = await _request(
          owner,
          client
              .from(table)
              .delete()
              .eq('lawyer_user_id', owner)
              .eq(column, value)
              .select(column),
        );
        if (rows.length != 1 || rows.single[column] != value) {
          throw StateError('Delete unconfirmed');
        }
      }
    }

    Future<void> sync<T extends Object>(
      String table,
      String column,
      List<T> before,
      List<T> after,
    ) async {
      final oldSet = before.toSet();
      final newSet = after.toSet();
      for (final item in newSet.difference(oldSet)) {
        await change(table, column, item, true);
      }
      for (final item in oldSet.difference(newSet)) {
        await change(table, column, item, false);
      }
    }

    await sync(
      'lawyer_languages',
      'language_code',
      original.languages,
      languages,
    );
    await sync('lawyer_courts', 'court_name', original.courts, courts);
    await sync(
      'lawyer_practice_areas',
      'practice_area_id',
      original.practiceAreaIds,
      practiceAreaIds,
    );
  }

  @override
  Future<void> updateContacts(
    String owner, {
    required String? phone,
    required String? emergencyPhone,
  }) async {
    final result = await _request(
      owner,
      client.rpc<dynamic>(
        'set_my_contacts',
        params: {'p_phone': phone, 'p_emergency_phone': emergencyPhone},
      ),
    );
    if (result != null) throw const FormatException('Invalid contact result');
  }

  @override
  Future<void> setOfficePin(
    String owner, {
    required bool share,
    double? latitude,
    double? longitude,
  }) async {
    if (share &&
        (latitude == null ||
            longitude == null ||
            !latitude.isFinite ||
            !longitude.isFinite ||
            latitude < -90 ||
            latitude > 90 ||
            longitude < -180 ||
            longitude > 180)) {
      throw const FormatException('Invalid office location');
    }
    final result = await _request(
      owner,
      client.rpc<dynamic>(
        'set_my_lawyer_office_pin',
        params: {
          'p_share_pin': share,
          'p_latitude': share ? latitude : null,
          'p_longitude': share ? longitude : null,
        },
      ),
    );
    if (result != null) throw const FormatException('Invalid pin result');
  }
}
