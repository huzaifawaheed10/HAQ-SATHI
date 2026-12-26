/// What happened to a request to read a text aloud.
enum ReadStart {
  started,

  /// The phone has no voice for the language.
  noVoice,
  failed,

  /// [ReadAloud.stop] was called before the voice started.
  stopped,
}

/// Reads a text with the phone's own voice (FR-8).
abstract interface class ReadAloud {
  /// [onEnd] runs when the reading ends by itself or breaks off with an error.
  /// It does not run after [stop].
  Future<ReadStart> read(
    String text, {
    required bool urdu,
    required void Function(bool failed) onEnd,
  });

  Future<void> stop();
}
