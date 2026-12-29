import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../cases/domain/voice_note.dart';
import '../../contacts/data/gone_contacts.dart';
import '../../contacts/domain/contact_state.dart';

final citizenHistoryRepositoryProvider = Provider<CitizenHistoryRepository>(
  (ref) => CitizenHistoryRepository(ref.watch(supabaseClientProvider)),
);

/// A consultation request the citizen sent to a lawyer.
class SentRequest {
  const SentRequest(
    this.description,
    this.status, {
    required this.id,
    this.lawyerId,
    this.lawyerName,
    this.wasAccepted = false,
    this.stars,
    this.purpose,
    this.sentAt,
    this.contact = ContactState.active,
  });
  final String id;
  final String? lawyerId;

  /// Null while the lawyer is not listed, empty for a lawyer without a name.
  final String? lawyerName;

  /// The lawyer accepted it once, also when it has ended since then. Only then
  /// can the citizen rate that lawyer.
  final bool wasAccepted;

  /// The stars that the citizen gave this lawyer, on any request.
  final int? stars;
  final String description;

  /// sent, accepted, declined or cancelled.
  final String status;

  /// emergency, legal_issue or consultation.
  final String? purpose;
  final DateTime? sentAt;

  /// Whether the lawyer of an accepted request is still there.
  final ContactState contact;
}

/// An update the lawyer chose to show the client.
class CaseUpdate {
  const CaseUpdate(this.body, {this.postedAt});
  final String body;
  final DateTime? postedAt;
}

/// A case a lawyer shared with the citizen.
class SharedCase {
  const SharedCase({
    this.id,
    required this.title,
    required this.court,
    required this.stage,
    required this.progressPercent,
    this.lawyerName,
    this.hearingAt,
    this.updates = const [],
    this.withdrawn = false,
    this.voiceNote,
    this.contact = ContactState.active,
  });
  final String? id;
  final String title;
  final String court;

  /// What the lawyer said for this client.
  final VoiceNote? voiceNote;

  /// filed, hearing, evidence, arguments, judgment or closed.
  final String stage;
  final int progressPercent;

  /// As in [SentRequest].
  final String? lawyerName;
  final DateTime? hearingAt;

  /// Newest first.
  final List<CaseUpdate> updates;
  final bool withdrawn;

  /// Whether the lawyer is still there.
  final ContactState contact;
}

class CitizenHistory {
  const CitizenHistory(this.requests, this.cases);
  final List<SentRequest> requests;
  final List<SharedCase> cases;
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

class CitizenHistoryRepository {
  CitizenHistoryRepository(this.client);
  final SupabaseClient client;

  Future<CitizenHistory> load(String owner) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    Future<List<Map<String, dynamic>>> read(
      PostgrestTransformBuilder<List<Map<String, dynamic>>> query,
    ) async {
      final result = await query
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
      if (client.auth.currentSession?.user.id != owner) {
        throw StateError('Session changed');
      }
      return result;
    }

    final [requests, cases, ratings, voices] = await Future.wait([
      read(
        client
            .from('consultation_requests')
            .select(
              'id,lawyer_id,description,status,purpose,created_at,accepted_at',
            )
            .eq('citizen_id', owner)
            .order('created_at', ascending: false),
      ),
      read(
        client
            .from('case_shares')
            .select(
              'case_id,lawyer_user_id,title,court,stage,progress_percent,hearing_at,withdrawn_at',
            )
            .eq('citizen_id', owner)
            .order('shared_at', ascending: false),
      ),
      read(
        client
            .from('lawyer_ratings')
            .select('lawyer_id,stars')
            .eq('citizen_id', owner),
      ),
      // The server gives only those that this citizen may hear.
      read(client.from('case_voice_notes').select(voiceNoteColumns)),
    ]);
    final stars = {
      for (final r in ratings) r['lawyer_id']: (r['stars'] as num).toInt(),
    };
    final voiceNotes = {
      for (final r in voices) r['case_id']: VoiceNote.parse(r),
    };
    // The server gives a name only for a lawyer who is listed.
    final lawyerIds = {
      for (final r in requests) r['lawyer_id'] as String,
      for (final r in cases) r['lawyer_user_id'] as String,
    };
    final names = {
      if (lawyerIds.isNotEmpty)
        for (final r in await read(
          client
              .from('lawyer_public_profiles')
              .select('user_id,display_name')
              .inFilter('user_id', lawyerIds.toList()),
        ))
          r['user_id']: (r['display_name'] as String?)?.trim() ?? '',
    };
    final gone =
        cases.isEmpty && !requests.any((r) => r['status'] == 'accepted')
        ? const <String, ContactState>{}
        : await loadGoneContacts(client, session);
    final sharedCases = <SharedCase>[];
    for (final r in cases) {
      final updates = await read(
        client
            .from('case_updates')
            .select('body,posted_at')
            .eq('case_id', r['case_id'] as String)
            .eq('visible_to_client', true)
            .order('posted_at', ascending: false),
      );
      sharedCases.add(
        SharedCase(
          id: r['case_id'] as String,
          title: r['title'] as String,
          court: r['court'] as String,
          stage: r['stage'] as String,
          progressPercent: (r['progress_percent'] as num?)?.toInt() ?? 0,
          lawyerName: names[r['lawyer_user_id']],
          hearingAt: _time(r['hearing_at']),
          updates: updates
              .map(
                (u) => CaseUpdate(
                  u['body'] as String,
                  postedAt: _time(u['posted_at']),
                ),
              )
              .toList(growable: false),
          withdrawn: r['withdrawn_at'] != null,
          voiceNote: voiceNotes[r['case_id']],
          contact: gone[r['case_id']] ?? ContactState.active,
        ),
      );
    }
    return CitizenHistory(
      requests
          .map(
            (r) => SentRequest(
              r['description'] as String,
              r['status'] as String,
              id: r['id'] as String,
              lawyerId: r['lawyer_id'] as String,
              lawyerName: names[r['lawyer_id']],
              wasAccepted: r['accepted_at'] != null,
              stars: stars[r['lawyer_id']],
              purpose: r['purpose'] as String?,
              sentAt: _time(r['created_at']),
              contact: gone[r['id']] ?? ContactState.active,
            ),
          )
          .toList(growable: false),
      sharedCases,
    );
  }
}
