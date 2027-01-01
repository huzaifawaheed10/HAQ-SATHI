import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/safety_repository.dart';
import '../domain/safety.dart';

/// Blocks the person behind [target], after saying what that does.
Future<void> blockPerson(
  BuildContext context,
  WidgetRef ref,
  SafetyTarget target, {
  VoidCallback? onStart,
  VoidCallback? onDone,
}) async {
  final text = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => HaqDialog(
      title: Text(text.blockTitle),
      content: Text(text.blockWhatItDoes),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(text.blockConfirm),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final owner = ref.read(signedInUserProvider);
  if (owner == null) return;
  final messenger = ScaffoldMessenger.of(context);
  onStart?.call();
  var message = text.blockDone;
  try {
    await ref.read(safetyRepositoryProvider).block(owner, target);
  } on SafetyFailure catch (failure) {
    message = failure.problem == SafetyProblem.nobodyThere
        ? text.blockNobody
        : text.blockFailed;
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
  if (context.mounted) onDone?.call();
}

/// A lawyer's report about the citizen of a request or a case.
Future<void> reportCitizen(BuildContext context, SafetyTarget target) async {
  final messenger = ScaffoldMessenger.of(context);
  final sent = AppLocalizations.of(context).reportPersonSent;
  final done = await showDialog<bool>(
    context: context,
    builder: (_) => _ReportDialog(target),
  );
  if (done == true) messenger.showSnackBar(SnackBar(content: Text(sent)));
}

class _ReportDialog extends ConsumerStatefulWidget {
  const _ReportDialog(this.target);
  final SafetyTarget target;

  @override
  ConsumerState<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends ConsumerState<_ReportDialog> {
  final _reason = TextEditingController();
  final _details = TextEditingController();
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _reason.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = AppLocalizations.of(context);
    final reason = _reason.text.trim();
    final details = _details.text.trim();
    final owner = ref.read(signedInUserProvider);
    if (owner == null) return;
    if (reason.isEmpty) {
      setState(() => _problem = text.reportPersonNeedsReason);
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(safetyRepositoryProvider)
          .reportCitizen(
            owner,
            widget.target,
            reason,
            details.isEmpty ? null : details,
          );
    } on SafetyFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = switch (failure.problem) {
          SafetyProblem.alreadyReported => text.reportPersonAlready,
          SafetyProblem.nobodyThere ||
          SafetyProblem.refused => text.reportPersonRefused,
          SafetyProblem.unconfirmed => text.reportPersonFailed,
        };
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return HaqDialog(
      title: Text(text.reportPerson),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(text.reportPersonWho),
          LabeledField(
            label: text.reportPersonReason,
            child: TextField(
              controller: _reason,
              maxLength: 120,
              minLines: 1,
              maxLines: longestTyped,
              keyboardType: TextInputType.text,
              inputFormatters: [noLineBreak],
              enableIMEPersonalizedLearning: false,
            ),
          ),
          LabeledField(
            label: text.reportPersonDetails,
            child: TextField(
              controller: _details,
              maxLength: 4000,
              minLines: 2,
              maxLines: 5,
              enableIMEPersonalizedLearning: false,
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_problem case final problem?)
            Text(
              problem,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: _busy ? null : _send,
          child: Text(text.reportPersonSend),
        ),
      ],
    );
  }
}
