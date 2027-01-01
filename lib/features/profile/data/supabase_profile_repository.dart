import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../discovery/data/supabase_lawyer_directory.dart';
import '../../discovery/domain/lawyer.dart';
import '../domain/profile.dart';

final class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<BasicProfile> basic(String userId) => guardRemote(() async {
    final row = await _client
        .from('profiles')
        .select('display_name, city')
        .eq('user_id', userId)
        .single();
    return (
      name: row['display_name'] as String? ?? '',
      city: row['city'] as String?,
    );
  });

  @override
  Future<void> saveBasic(
    String userId, {
    required String name,
    String? city,
  }) => guardRemote(() async {
    final rows = await _client
        .from('profiles')
        .update({'display_name': name, 'city': city})
        .eq('user_id', userId)
        .select('user_id');
    // Row security hides rows instead of failing; never report a false save.
    if (rows.isEmpty) throw const AppException(AppErrorKind.permission);
  });

  @override
  Future<Contacts> contacts() => guardRemote(() async {
    final rows = await _client.rpc<List<dynamic>>('get_my_contacts');
    if (rows.isEmpty) return (phone: null, emergencyPhone: null);
    final row = rows.first as Map<String, dynamic>;
    return (
      phone: row['phone'] as String?,
      emergencyPhone: row['emergency_phone'] as String?,
    );
  });

  @override
  Future<void> saveContacts({String? phone, String? emergencyPhone}) =>
      guardRemote(
        () => _client.rpc<dynamic>(
          'set_my_contacts',
          params: {'p_phone': phone, 'p_emergency_phone': emergencyPhone},
        ),
      );

  @override
  Future<LawyerApplication?> application() => guardRemote(() async {
    final rows = await _client.rpc<List<dynamic>>('get_my_lawyer_application');
    if (rows.isEmpty) return null;
    final row = rows.first as Map<String, dynamic>;
    return LawyerApplication(
      submittedLicense: row['submitted_license'] as String,
      barCouncil: row['bar_council'] as String,
      verifiedLicense: row['verified_license'] as String?,
      rejectionReason: row['rejection_reason'] as String?,
      suspensionReason: row['suspension_reason'] as String?,
    );
  });

  @override
  Future<void> apply({required String license, required String barCouncil}) =>
      guardRemote(
        () => _client.rpc<dynamic>(
          'submit_lawyer_application',
          params: {'p_submitted_license': license, 'p_bar_council': barCouncil},
        ),
      );

  @override
  Future<Lawyer?> lawyer(String userId) => guardRemote(() async {
    final row = await _client
        .from('lawyer_public_profiles')
        .select(lawyerColumns)
        .eq('user_id', userId)
        .maybeSingle();
    return row == null ? null : parseLawyer(row);
  });

  @override
  Future<void> saveLawyer(Lawyer current, LawyerProfileEdit edit) =>
      guardRemote(() async {
        await _updateLawyer(current.id, {
          'city': edit.city,
          'experience_years': edit.experienceYears,
          'consultation_fee_paisa': edit.feePaisa,
          'bio': edit.bio,
          'education': edit.education,
          'office_address': edit.officeAddress,
          'office_hours': edit.officeHours,
          'case_highlights': edit.caseHighlights,
        });
        await _sync<int>(
          current.id,
          table: 'lawyer_practice_areas',
          column: 'practice_area_id',
          before: {for (final area in current.areas) area.id},
          after: edit.areaIds,
        );
        await _sync<String>(
          current.id,
          table: 'lawyer_languages',
          column: 'language_code',
          before: current.languages.toSet(),
          after: edit.languages,
        );
        await _sync<String>(
          current.id,
          table: 'lawyer_courts',
          column: 'court_name',
          before: current.courts.toSet(),
          after: edit.courts,
        );
      }, timeout: const Duration(seconds: 40));

  Future<void> _sync<T extends Object>(
    String userId, {
    required String table,
    required String column,
    required Set<T> before,
    required Set<T> after,
  }) async {
    final added = after.difference(before);
    final removed = before.difference(after);
    if (added.isNotEmpty) {
      await _client.from(table).insert([
        for (final value in added) {'lawyer_user_id': userId, column: value},
      ]);
    }
    for (final value in removed) {
      await _client
          .from(table)
          .delete()
          .eq('lawyer_user_id', userId)
          .eq(column, value);
    }
  }

  Future<void> _updateLawyer(String userId, Map<String, Object?> values) async {
    final rows = await _client
        .from('lawyer_public_profiles')
        .update(values)
        .eq('user_id', userId)
        .select('user_id');
    if (rows.isEmpty) throw const AppException(AppErrorKind.permission);
  }

  @override
  Future<void> setAvailability(
    String userId, {
    required bool available,
    required bool takesFreeCases,
  }) => guardRemote(
    () => _updateLawyer(userId, {
      'available': available,
      'accepts_pro_bono': takesFreeCases,
    }),
  );

  @override
  Future<void> setOfficePin(({double latitude, double longitude})? pin) =>
      guardRemote(
        () => _client.rpc<dynamic>(
          'set_my_lawyer_office_pin',
          params: {
            'p_latitude': pin?.latitude,
            'p_longitude': pin?.longitude,
            'p_share_pin': pin != null,
          },
        ),
      );
}
