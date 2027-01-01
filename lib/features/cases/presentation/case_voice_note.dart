import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/platform/voice.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/voice_note_repository.dart';
import '../domain/voice_note.dart';
import 'voice_note_row.dart';

String _say(AppLocalizations text, Object error) =>
    error is VoiceNoteFailure && error.problem == VoiceNoteProblem.blocked
    ? text.refusedBlocked
    : text.voiceNoteNotDone;

/// Lets the lawyer record a voice note and share it with the client of a case.
Future<void> addVoiceNote(
  BuildContext context, {
  required String lawyerId,
  required String caseId,
  required VoidCallback onDone,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddVoiceNote(lawyerId, caseId),
  );
  if (saved == true) onDone();
}

class _AddVoiceNote extends ConsumerStatefulWidget {
  const _AddVoiceNote(this.lawyerId, this.caseId);
  final String lawyerId;
  final String caseId;

  @override
  ConsumerState<_AddVoiceNote> createState() => _AddVoiceNoteState();
}

class _AddVoiceNoteState extends ConsumerState<_AddVoiceNote> {
  VoiceRecording? _recording;
  bool _busy = false;
  String? _problem;

  Future<void> _share(VoiceRecording recording) async {
    final text = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(voiceNoteRepositoryProvider)
          .save(widget.lawyerId, widget.caseId, recording);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = _say(text, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final recording = _recording;
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: sheetMargins,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                text.voiceNoteForClient,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              VoiceRecorderRow(
                recording: recording,
                enabled: !_busy,
                onChanged: (now) => setState(() => _recording = now),
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_problem case final problem?)
                HaqActionNotice(message: problem),
              FilledButton(
                onPressed: _busy || recording == null
                    ? null
                    : () => _share(recording),
                child: Text(text.voiceNoteShare),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Removes the voice note of a case, after a question.
Future<void> removeVoiceNote(
  BuildContext context,
  WidgetRef ref, {
  required String lawyerId,
  required String caseId,
  required VoidCallback onDone,
}) async {
  final text = AppLocalizations.of(context);
  final sure = await showDialog<bool>(
    context: context,
    builder: (dialog) => HaqDialog(
      title: Text(text.voiceNoteRemoveTitle),
      content: Text(text.voiceNoteRemoveWhat),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(text.voiceNoteRemove),
        ),
      ],
    ),
  );
  if (sure != true || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(voiceNoteRepositoryProvider).remove(lawyerId, caseId);
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(_say(text, error))));
    return;
  }
  onDone();
}
