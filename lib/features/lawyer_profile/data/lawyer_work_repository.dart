import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../cases/domain/case_fee.dart';
import '../../cases/domain/case_progress.dart' show CaseSharing;
import '../../cases/domain/voice_note.dart';
import '../../contacts/data/gone_contacts.dart';
import '../../contacts/domain/contact_state.dart';

final lawyerWorkRepositoryProvider = Provider<LawyerWorkRepository>(
  (ref) => LawyerWorkRepository(ref.watch(supabaseClientProvider)),
);

class LawyerWorkItem {
  const LawyerWorkItem({
    required this.id,
    required this.title,
    required this.status,
    this.sharing = CaseSharing.private,
    this.body,
    this.createdAt,
    this.articles = const [],
    this.clientName,
    this.court,
    this.hearingAt,
    this.reminderMinutes,
    this.feePaisa = 0,
    this.feeStatus,
    this.citizenName,
    this.citizenCity,
    this.voiceNote,
    this.contact = ContactState.active,
  });
  final String id;
  final String title;
  final String status;
  final CaseSharing sharing;
  // Request only: the citizen's situation text, when it was sent, and matched article numbers.
  final String? body;
  final DateTime? createdAt;
  final List<String> articles;
  // Request only: who wrote, while the request is new or accepted.
  final String? citizenName;
  final String? citizenCity;
  // Case only: values the current get_my_cases query already returns.
  final String? clientName;
  final String? court;
  final DateTime? hearingAt;
  final int? reminderMinutes;
  final int feePaisa;

  /// Null when the server sent a status this app does not know.
  final FeeStatus? feeStatus;
  final VoiceNote? voiceNote;

  /// Whether the citizen of an accepted request or a case is still there.
  final ContactState contact;
}

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

class LawyerWorkRepository {
  LawyerWorkRepository(this.client);
  final SupabaseClient client;

  Future<void> decide(String owner, String requestId, bool accept) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    await client
        .rpc<dynamic>(
          'decide_consultation_request',
          params: {
            'p_request_id': requestId,
            'p_decision': accept ? 'accepted' : 'declined',
            'p_lawyer_shares_phone': false,
          },
        )
        .setHeader('Authorization', 'Bearer ${session.accessToken}')
        .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
    if (client.auth.currentSession?.user.id != owner) {
      throw StateError('Session changed');
    }
  }

  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != owner) {
      throw StateError('Session unavailable');
    }
    Future<List<Map<String, dynamic>>> read(
      PostgrestTransformBuilder<List<Map<String, dynamic>>> query,
    ) async {
      final rows = await query
          .setHeader('Authorization', 'Bearer ${session.accessToken}')
          .retry(enabled: false, requestTimeout: const Duration(seconds: 15));
      if (client.auth.currentSession?.user.id != owner) {
        throw StateError('Session changed');
      }
      return rows;
    }

    final rows = await read(
      cases
          ? client.rpc<List<Map<String, dynamic>>>(
              'get_my_cases',
              params: const {},
              get: true,
            )
          : client
                .from('consultation_requests')
                .select('id,purpose,description,status,created_at')
                .eq('lawyer_id', owner)
                .order('created_at', ascending: false),
    );
    if (rows.isEmpty) return const [];
    // What belongs to the rows, for all of them at once.
    final articlesByRequest = <String, List<String>>{};
    final citizens = <Object?, Map<String, dynamic>>{};
    final sharing = <Object?, CaseSharing>{};
    final voiceNotes = <Object?, VoiceNote>{};
    var gone = const <String, ContactState>{};
    Future<void> articles() async {
      final links = await read(
        client
            .from('request_articles')
            .select('request_id,article_no')
            .inFilter('request_id', [
              for (final row in rows) row['id'] as String,
            ]),
      );
      for (final link in links) {
        articlesByRequest
            .putIfAbsent(link['request_id'] as String, () => [])
            .add('${link['article_no']}');
      }
    }

    // Who wrote each request. A server that cannot say leaves it out, and so
    // does a failure here: the requests matter more than the names.
    Future<void> names() async {
      try {
        final people = await read(
          client.rpc<List<Map<String, dynamic>>>(
            'get_my_request_citizens',
            params: const {},
            get: true,
          ),
        );
        for (final person in people) {
          citizens[person['request_id']] = person;
        }
      } catch (_) {}
    }

    // A case keeps its share after sharing was stopped.
    Future<void> shares() async {
      final shares = await read(
        client
            .from('case_shares')
            .select('case_id,withdrawn_at')
            .eq('lawyer_user_id', owner),
      );
      for (final share in shares) {
        sharing[share['case_id']] = share['withdrawn_at'] == null
            ? CaseSharing.shared
            : CaseSharing.stopped;
      }
    }

    Future<void> voices() async {
      final notes = await read(
        client
            .from('case_voice_notes')
            .select(voiceNoteColumns)
            .eq('lawyer_user_id', owner),
      );
      for (final note in notes) {
        voiceNotes[note['case_id']] = VoiceNote.parse(note);
      }
    }

    await Future.wait([
      if (cases) ...[shares(), voices()] else ...[articles(), names()],
      if (cases || rows.any((row) => row['status'] == 'accepted'))
        loadGoneContacts(client, session).then((found) => gone = found),
    ]);
    if (client.auth.currentSession?.user.id != owner) {
      throw StateError('Session changed');
    }
    final result = <LawyerWorkItem>[];
    for (final row in rows) {
      final id = (cases ? row['case_id'] : row['id']) as String;
      final hearing = cases ? row['hearing_at'] as String? : null;
      final created = cases ? null : row['created_at'] as String?;
      result.add(
        LawyerWorkItem(
          id: id,
          title: cases ? row['title'] as String : row['purpose'] as String,
          status: (cases ? row['stage'] : row['status']) as String,
          sharing: sharing[id] ?? CaseSharing.private,
          body: cases ? null : row['description'] as String?,
          createdAt: created == null ? null : DateTime.tryParse(created),
          articles: articlesByRequest[id] ?? const [],
          clientName: cases ? row['client_name'] as String? : null,
          court: cases ? row['court'] as String? : null,
          hearingAt: hearing == null ? null : DateTime.tryParse(hearing),
          reminderMinutes: cases ? row['reminder_minutes'] as int? : null,
          feePaisa: cases ? row['fee_amount_paisa'] as int : 0,
          feeStatus: cases ? FeeStatus.parse(row['payment_status']) : null,
          voiceNote: voiceNotes[id],
          citizenName: _text(citizens[id]?['display_name']),
          citizenCity: _text(citizens[id]?['city']),
          contact: gone[id] ?? ContactState.active,
        ),
      );
    }
    return result;
  }
}
