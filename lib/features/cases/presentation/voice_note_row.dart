import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/platform/voice.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/voice_note_repository.dart';
import '../domain/voice_note.dart';

String _withLength(BuildContext context, String words, int seconds) {
  final length = voiceLength(seconds);
  return '$words · ${isUrduContext(context) ? isolated(length) : length}';
}

/// The box of a voice note: a round button, a text and what is at its end.
class _Box extends StatelessWidget {
  const _Box({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.label,
    this.busy = false,
    this.onPage = false,
    this.end,
    this.problem,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final String label;
  final bool busy;

  /// A card of its own on a page, not a box in a card.
  final bool onPage;
  final Widget? end;
  final String? problem;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Container(
          padding: onPage
              ? const EdgeInsetsDirectional.fromSTEB(6, 6, 14, 6)
              : const EdgeInsetsDirectional.fromSTEB(4, 1, 12, 1),
          decoration: BoxDecoration(
            color: onPage ? p.card : p.bg,
            border: Border.all(color: p.line),
            borderRadius: BorderRadius.circular(onPage ? 16 : 12),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: tooltip,
                onPressed: onPressed,
                icon: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: HaqPalette.accent,
                    shape: BoxShape.circle,
                  ),
                  child: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(icon, size: 20, color: Colors.white),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              if (end case final end?) ...[const SizedBox(width: 8), end],
            ],
          ),
        ),
        if (problem case final problem?) HaqActionNotice(message: problem),
      ],
    );
  }
}

/// Plays a voice note. [sound] gives it, once.
class _Player extends ConsumerStatefulWidget {
  const _Player({
    super.key,
    required this.label,
    required this.seconds,
    required this.sound,
    this.onPage = false,
    this.end,
  });
  final String label;
  final int seconds;
  final Future<Uint8List> Function() sound;
  final bool onPage;
  final Widget? end;

  @override
  ConsumerState<_Player> createState() => _PlayerState();
}

class _PlayerState extends ConsumerState<_Player> {
  late final PhoneVoice _voice = ref.read(phoneVoiceProvider);
  Uint8List? _sound;
  bool _loading = false;
  bool _playing = false;
  bool _failed = false;

  @override
  void dispose() {
    if (_playing) unawaited(_voice.stopPlaying());
    super.dispose();
  }

  Future<void> _play() async {
    setState(() {
      _failed = false;
      _loading = _sound == null;
    });
    var failed = false;
    try {
      final sound = _sound ??= await widget.sound();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _playing = true;
      });
      await _voice.play(sound);
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _playing = false;
      _failed = failed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return _Box(
      icon: _playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
      tooltip: _playing ? text.voiceNoteStopPlaying : text.voiceNotePlay,
      onPressed: _loading
          ? null
          : _playing
          ? _voice.stopPlaying
          : _play,
      busy: _loading,
      label: _withLength(context, widget.label, widget.seconds),
      onPage: widget.onPage,
      end: widget.end,
      problem: _failed ? text.voiceNoteNoSound : null,
    );
  }
}

/// The saved voice note of a case, for its lawyer or its client.
class CaseVoiceNote extends ConsumerWidget {
  const CaseVoiceNote({
    super.key,
    required this.userId,
    required this.note,
    required this.label,
    this.end,
  });
  final String userId;
  final VoiceNote note;
  final String label;
  final Widget? end;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Player(
    // Another note is another sound.
    key: ValueKey(note.path),
    label: label,
    seconds: note.seconds,
    sound: () => ref.read(voiceNoteRepositoryProvider).sound(userId, note.path),
    end: end,
  );
}

/// Records a voice note for the client. What was recorded can be heard and
/// removed before it goes anywhere.
class VoiceRecorderRow extends ConsumerStatefulWidget {
  const VoiceRecorderRow({
    super.key,
    required this.recording,
    required this.onChanged,
    this.enabled = true,
    this.onPage = false,
  });
  final VoiceRecording? recording;
  final ValueChanged<VoiceRecording?> onChanged;
  final bool enabled;

  /// It stands on a page and not in a card.
  final bool onPage;

  @override
  ConsumerState<VoiceRecorderRow> createState() => _VoiceRecorderRowState();
}

class _VoiceRecorderRowState extends ConsumerState<VoiceRecorderRow> {
  late final PhoneVoice _voice = ref.read(phoneVoiceProvider);
  bool _busy = false;
  Timer? _clock;
  int _seconds = 0;
  String? _problem;

  bool get _recording => _clock != null;

  @override
  void dispose() {
    if (_recording || _busy) unawaited(_voice.discard());
    _clock?.cancel();
    super.dispose();
  }

  String _say(Object error) {
    final text = AppLocalizations.of(context);
    return error is VoiceUnavailable && error.problem == VoiceProblem.denied
        ? text.voiceNoteDenied
        : text.voiceNoteNoRecording;
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _problem = null;
      _seconds = 0;
    });
    String? problem;
    try {
      await _voice.record();
    } catch (error) {
      if (mounted) problem = _say(error);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
      if (problem == null) {
        _clock = Timer.periodic(const Duration(seconds: 1), (_) {
          setState(() => _seconds++);
          if (_seconds >= voiceNoteMaxSeconds) unawaited(_stop());
        });
      }
    });
  }

  Future<void> _stop() async {
    _clock?.cancel();
    setState(() {
      _clock = null;
      _busy = true;
    });
    VoiceRecording? recording;
    try {
      recording = await _voice.stopRecording();
    } catch (_) {
      // Said below: there is no recording.
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (recording == null) {
        _problem = AppLocalizations.of(context).voiceNoteNoRecording;
      }
    });
    if (recording != null) widget.onChanged(recording);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    if (widget.recording case final recording?) {
      return _Player(
        key: ObjectKey(recording),
        label: text.voiceNoteForClient,
        seconds: recording.seconds,
        sound: () async => recording.bytes,
        onPage: widget.onPage,
        end: TextButton(
          onPressed: widget.enabled ? () => widget.onChanged(null) : null,
          child: Text(text.voiceNoteRemove),
        ),
      );
    }
    return _Box(
      icon: _recording ? Icons.stop_rounded : Icons.mic_none_rounded,
      tooltip: _recording ? text.voiceNoteStop : text.voiceNoteRecord,
      onPressed: _busy || !widget.enabled
          ? null
          : _recording
          ? _stop
          : _start,
      label: _recording
          ? _withLength(context, text.voiceNoteRecording, _seconds)
          : text.voiceNoteAdd,
      onPage: widget.onPage,
      problem: _problem,
    );
  }
}
