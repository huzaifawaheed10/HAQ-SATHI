import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/ids/new_id.dart';
import '../../../core/network/request_limit.dart';
import '../../../core/platform/voice.dart';
import '../../../core/supabase/server_refusal.dart';
import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/voice_note.dart';

final voiceNoteRepositoryProvider = Provider<VoiceNoteRepository>(
  (ref) => SupabaseVoiceNoteRepository(ref.watch(supabaseClientProvider)),
);

/// The sound goes to the private storage first and then on the case. A file
/// that no case holds is deleted again.
final class SupabaseVoiceNoteRepository implements VoiceNoteRepository {
  const SupabaseVoiceNoteRepository(this.client);
  final SupabaseClient client;

  /// Up to a minute of sound on a slow connection.
  static const _fileLimit = Duration(seconds: 45);

  StorageFileApi get _files => client.storage.from('voice-notes');

  void _mustBe(String userId) {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || session.user.id != userId) {
      throw const VoiceNoteFailure(VoiceNoteProblem.notDone);
    }
  }

  VoiceNoteFailure _failure(Object error) => VoiceNoteFailure(
    error is PostgrestException && error.code == 'PT403'
        ? VoiceNoteProblem.blocked
        : VoiceNoteProblem.notDone,
  );

  Future<T> _try<T>(Future<T> Function() task) async {
    try {
      return await task();
    } catch (error) {
      throw _failure(error);
    }
  }

  /// A file that stays behind is deleted with the account at the latest.
  Future<void> _delete(String path) async {
    try {
      await _files.remove([path]).timeout(requestLimit);
    } catch (_) {}
  }

  @override
  Future<void> save(
    String lawyerId,
    String caseId,
    VoiceRecording recording,
  ) async {
    _mustBe(lawyerId);
    final path = '$lawyerId/$caseId/${newId()}.m4a';
    await _try(
      () => _files
          .uploadBinary(
            path,
            recording.bytes,
            fileOptions: const FileOptions(contentType: 'audio/mp4'),
            retryAttempts: 0,
          )
          .timeout(_fileLimit),
    );
    final Object? replaced;
    try {
      replaced = await client
          .rpc<dynamic>(
            'save_case_voice_note',
            params: {
              'p_case_id': caseId,
              'p_object_path': path,
              'p_seconds': recording.seconds,
            },
          )
          .retry(enabled: false, requestTimeout: requestLimit);
    } on PostgrestException catch (error) {
      // Without a clear answer the case may hold the file, so it stays.
      if (serverRefused(error)) await _delete(path);
      throw _failure(error);
    } catch (error) {
      throw _failure(error);
    }
    if (replaced is String) await _delete(replaced);
  }

  @override
  Future<void> remove(String lawyerId, String caseId) async {
    _mustBe(lawyerId);
    final removed = await _try<Object?>(
      () => client
          .rpc<dynamic>('remove_case_voice_note', params: {'p_case_id': caseId})
          .retry(enabled: false, requestTimeout: requestLimit),
    );
    if (removed is String) await _delete(removed);
  }

  @override
  Future<Uint8List> sound(String userId, String path) async {
    _mustBe(userId);
    return _try(() => _files.download(path).timeout(_fileLimit));
  }
}
