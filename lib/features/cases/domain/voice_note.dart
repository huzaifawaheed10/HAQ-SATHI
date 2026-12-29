import 'dart:typed_data';

import '../../../core/platform/voice.dart';

/// The voice note on a case: where its sound is and how long it is.
final class VoiceNote {
  const VoiceNote(this.path, this.seconds);
  final String path;
  final int seconds;

  /// As on a clock: 0:24.
  String get length => voiceLength(seconds);

  /// From a row of case_voice_notes with [voiceNoteColumns].
  static VoiceNote parse(Map<String, dynamic> row) =>
      VoiceNote(row['object_path'] as String, (row['seconds'] as num).toInt());
}

const voiceNoteColumns = 'case_id,object_path,seconds';

String voiceLength(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

enum VoiceNoteProblem {
  notDone,

  /// Refused because one of the two blocked the other.
  blocked,
}

final class VoiceNoteFailure implements Exception {
  const VoiceNoteFailure(this.problem);
  final VoiceNoteProblem problem;
}

/// The voice note of a lawyer for the client of a shared case. Only these two
/// can hear it. Every method throws [VoiceNoteFailure].
abstract interface class VoiceNoteRepository {
  /// Puts [recording] on the case, in place of an older one.
  Future<void> save(String lawyerId, String caseId, VoiceRecording recording);
  Future<void> remove(String lawyerId, String caseId);

  /// The sound at [path], for the lawyer or the client [userId].
  Future<Uint8List> sound(String userId, String path);
}
