import 'dart:async';
import 'dart:typed_data';

import 'package:haqsathi/core/platform/voice.dart';
import 'package:haqsathi/features/cases/domain/voice_note.dart';

/// A microphone and a loudspeaker that only note what they are asked.
final class FakeVoice implements PhoneVoice {
  VoiceProblem? recordProblem;
  VoiceProblem? playProblem;
  VoiceRecording? recording = VoiceRecording(Uint8List.fromList([1, 2]), 24);
  final calls = <String>[];
  final played = <Uint8List>[];
  Completer<void>? _playing;

  @override
  Future<void> record() async {
    calls.add('record');
    if (recordProblem case final problem?) throw VoiceUnavailable(problem);
  }

  @override
  Future<VoiceRecording?> stopRecording() async {
    calls.add('stop');
    return recording;
  }

  @override
  Future<void> discard() async => calls.add('discard');

  @override
  Future<void> play(Uint8List sound) async {
    calls.add('play');
    if (playProblem case final problem?) throw VoiceUnavailable(problem);
    played.add(sound);
    await (_playing = Completer()).future;
  }

  /// The sound is over.
  void end() => _playing?.complete();

  @override
  Future<void> stopPlaying() async {
    calls.add('stopPlaying');
    if (_playing case final playing? when !playing.isCompleted) {
      playing.complete();
    }
  }
}

final class FakeVoiceNotes implements VoiceNoteRepository {
  VoiceNoteProblem? problem;
  final saved = <(String caseId, VoiceRecording recording)>[];
  final removed = <String>[];
  final loaded = <String>[];

  void _answer() {
    if (problem case final problem?) throw VoiceNoteFailure(problem);
  }

  @override
  Future<void> save(
    String lawyerId,
    String caseId,
    VoiceRecording recording,
  ) async {
    _answer();
    saved.add((caseId, recording));
  }

  @override
  Future<void> remove(String lawyerId, String caseId) async {
    _answer();
    removed.add(caseId);
  }

  @override
  Future<Uint8List> sound(String userId, String path) async {
    loaded.add(path);
    _answer();
    return Uint8List.fromList([9]);
  }
}
