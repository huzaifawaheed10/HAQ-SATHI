import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/request_follow_up_repository.dart';

/// Asks for one to five stars for the lawyer who accepted [requestId]. The
/// answer is whether they were saved.
Future<bool> rateLawyer(
  BuildContext context, {
  required String owner,
  required String requestId,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final text = AppLocalizations.of(context);
  final stars = await showDialog<int>(
    context: context,
    builder: (_) => _RatingDialog(owner: owner, requestId: requestId),
  );
  if (stars == null) return false;
  messenger.showSnackBar(SnackBar(content: Text(text.rateDone(stars))));
  return true;
}

class _RatingDialog extends ConsumerStatefulWidget {
  const _RatingDialog({required this.owner, required this.requestId});
  final String owner;
  final String requestId;

  @override
  ConsumerState<_RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends ConsumerState<_RatingDialog> {
  int _stars = 0;
  bool _busy = false;
  RatingProblem? _problem;

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(requestFollowUpRepositoryProvider)
          .rate(widget.owner, widget.requestId, _stars);
      if (mounted) Navigator.pop(context, _stars);
    } on RatingFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = failure.problem;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    return HaqDialog(
      // Five stars of 48 dp also fit on a narrow phone.
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      title: Text(text.rateLawyer),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var star = 1; star <= 5; star++)
                IconButton(
                  onPressed: _busy ? null : () => setState(() => _stars = star),
                  tooltip: text.rateStars(star),
                  isSelected: star <= _stars,
                  color: p.goldInk,
                  icon: Icon(
                    star <= _stars ? HaqIcons.star : HaqIcons.starLine,
                    size: 32,
                  ),
                ),
            ],
          ),
          for (final part in [
            Text(
              text.rateNote,
              style: Theme.of(context).textTheme.bodySmall!
                  .copyWith(color: p.mute),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_problem case final problem?)
              Semantics(
                liveRegion: true,
                child: Text(switch (problem) {
                  RatingProblem.alreadyRated => text.rateAlready,
                  RatingProblem.refused => text.rateRefused,
                  RatingProblem.unconfirmed => text.rateFailed,
                }, style: TextStyle(color: p.redText)),
              ),
          ])
            // Under the title.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: part,
            ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: _busy || _stars == 0 ? null : _send,
          child: Text(text.rateSend),
        ),
      ],
    );
  }
}
