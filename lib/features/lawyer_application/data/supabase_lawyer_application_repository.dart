import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/ids/new_id.dart';
import '../../../core/network/request_limit.dart';
import '../../../core/supabase/own_files.dart';
import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../../lawyer_profile/domain/lawyer_profile.dart';
import '../domain/lawyer_application.dart';

final lawyerApplicationRepositoryProvider =
    Provider<LawyerApplicationRepository>(
      (ref) => SupabaseLawyerApplicationRepository(
        ref.watch(supabaseClientProvider),
      ),
    );

final class SupabaseLawyerApplicationRepository
    implements LawyerApplicationRepository {
  const SupabaseLawyerApplicationRepository(this.client);
  final SupabaseClient client;

  Session _session(String userId) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != userId) {
      throw StateError('Session unavailable');
    }
    return session;
  }

  Future<T> _request<T>(
    String userId,
    PostgrestTransformBuilder<T> query,
  ) async {
    final session = _session(userId);
    final result = await query
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    _session(userId);
    return result;
  }

  @override
  Future<LawyerApplication?> load(String userId) async {
    final rows = await _request(
      userId,
      client
          .rpc<dynamic>(
            'get_my_lawyer_application',
            params: const {},
            get: true,
          )
          .limit(2),
    );
    if (rows is! List || rows.length > 1) {
      throw const FormatException('Invalid application result count');
    }
    if (rows.isEmpty) return null;
    final row = rows.single;
    if (row is! Map<String, dynamic>) {
      throw const FormatException('Invalid application row');
    }
    final status = switch (row['status']) {
      'pending' => ApplicationStatus.pending,
      'rejected' => ApplicationStatus.rejected,
      _ => throw const FormatException('Unsupported application status'),
    };
    final license = row['submitted_license'];
    final council = row['bar_council'];
    final reason = row['rejection_reason'];
    // The same RPC already returns the submission and review times; a value
    // that is present but not a timestamp is malformed, like any other field.
    final submitted = row['submitted_at'];
    final submittedAt = submitted is String
        ? DateTime.tryParse(submitted)
        : null;
    final reviewed = row['reviewed_at'];
    final reviewedAt = reviewed is String ? DateTime.tryParse(reviewed) : null;
    final education = row['education'];
    final area = row['practice_area_id'];
    final photo = row['bar_card_path'];
    if (license is! String ||
        council is! String ||
        education is! String? ||
        area is! int? ||
        photo is! String? ||
        reason is! String? ||
        (submitted != null && submittedAt == null) ||
        (reviewed != null && reviewedAt == null) ||
        (status == ApplicationStatus.rejected &&
            (reason == null || reason.trim().isEmpty)) ||
        (status == ApplicationStatus.pending && reason != null)) {
      throw const FormatException('Invalid application response');
    }
    return LawyerApplication(
      status: status,
      license: license,
      barCouncil: council,
      education: education,
      practiceAreaId: area,
      barCardPath: photo,
      rejectionReason: reason,
      submittedAt: submittedAt,
      reviewedAt: reviewedAt,
    );
  }

  @override
  Future<Applicant> applicant(String userId) async {
    final (rows, areas) = await (
      _request(
        userId,
        client
            .from('profiles')
            .select('display_name,city')
            .eq('user_id', userId)
            .limit(2),
      ),
      _request(
        userId,
        client
            .from('practice_areas')
            .select('id,name_en,name_ur')
            .eq('is_active', true)
            .order('id', ascending: true),
      ),
    ).wait;
    if (rows case [
      {'display_name': final String? name, 'city': final String? city},
    ]) {
      return (
        name: name,
        city: city,
        areas: [
          for (final area in areas)
            LawyerPracticeArea(
              area['id'] as int,
              area['name_en'] as String,
              area['name_ur'] as String,
            ),
        ],
      );
    }
    throw const FormatException('Invalid profile response');
  }

  StorageFileApi get _photos => client.storage.from('bar-cards');

  /// Deletes the own photos except [keep]. What stays behind is deleted with
  /// the account at the latest.
  Future<void> _tidy(String userId, String? keep) async {
    try {
      final others = [
        for (final path in await ownFiles(_photos, userId))
          if (path != keep) path,
      ];
      if (others.isNotEmpty) await _photos.remove(others).timeout(requestLimit);
    } catch (_) {}
  }

  @override
  Future<void> submit(
    String userId,
    ApplicationEntries entries, {
    String? before,
  }) async {
    _session(userId);
    var path = entries.barCardPath;
    if (entries.photo case final photo?) {
      // A photo of a try that did not arrive. The server keeps at most five.
      await _tidy(userId, before);
      path = '$userId/${newId()}.jpg';
      try {
        await _photos
            .uploadBinary(
              path,
              photo,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
              retryAttempts: 0,
            )
            .timeout(const Duration(seconds: 45));
      } catch (_) {
        throw const BarCardNotSent();
      }
    }
    final Object? result;
    try {
      result = await _request(
        userId,
        client.rpc<dynamic>(
          'submit_lawyer_application',
          params: {
            'p_full_name': entries.fullName,
            'p_submitted_license': entries.license,
            'p_bar_council': entries.barCouncil,
            'p_education': entries.education,
            'p_bar_card_path': path,
            'p_city': entries.city,
            'p_practice_area_id': entries.practiceAreaId,
          },
        ),
      );
    } on PostgrestException catch (error) {
      // Without a clear answer the application may name the photo.
      if (path != before && serverRefused(error)) await _tidy(userId, before);
      rethrow;
    }
    if (result != null) {
      throw const FormatException('Invalid submission response');
    }
    if (path != before) await _tidy(userId, path);
  }
}
