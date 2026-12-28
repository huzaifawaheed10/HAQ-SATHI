import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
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
    builder: (dialog) => AlertDialog(
      title: Text(text.blockTitle),
      content: Text(text.blockWhatItDoes),
      actions: [
        TextButton(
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

class BlockButton extends ConsumerStatefulWidget {
  const BlockButton({super.key, required this.target, this.onBlocked});
  final SafetyTarget target;

  /// Reads the page again.
  final VoidCallback? onBlocked;

  @override
  ConsumerState<BlockButton> createState() => _BlockButtonState();
}

class _BlockButtonState extends ConsumerState<BlockButton> {
  bool _busy = false;

  Future<void> _block() => blockPerson(
    context,
    ref,
    widget.target,
    onStart: () => setState(() => _busy = true),
    onDone: () {
      setState(() => _busy = false);
      widget.onBlocked?.call();
    },
  );

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: _busy ? null : _block,
    icon: const Icon(Icons.block, size: 18),
    label: Text(AppLocalizations.of(context).block),
  );
}

/// A lawyer's report about the citizen of a request or a case.
class ReportCitizenButton extends StatelessWidget {
  const ReportCitizenButton({super.key, required this.target});
  final SafetyTarget target;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () async {
      final messenger = ScaffoldMessenger.of(context);
      final sent = AppLocalizations.of(context).reportPersonSent;
      final done = await showDialog<bool>(
        context: context,
        builder: (_) => _ReportDialog(target),
      );
      if (done == true) {
        messenger.showSnackBar(SnackBar(content: Text(sent)));
      }
    },
    icon: const Icon(Icons.flag_outlined, size: 18),
    label: Text(AppLocalizations.of(context).reportPerson),
  );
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
    return AlertDialog(
      title: Text(text.reportPerson),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text.reportPersonWho),
          TextField(
            controller: _reason,
            maxLength: 120,
            decoration: InputDecoration(labelText: text.reportPersonReason),
          ),
          TextField(
            controller: _details,
            maxLength: 4000,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(labelText: text.reportPersonDetails),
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
        TextButton(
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
