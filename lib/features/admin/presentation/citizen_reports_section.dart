import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/citizen_moderation_repository.dart';
import 'admin_page.dart';
import 'admin_activity_list.dart';
import 'admin_overview_screen.dart' show overviewCountsProvider;

typedef _Citizens = ({
  List<CitizenReport> open,
  List<SuspendedCitizen> suspended,
});

final _citizensProvider = FutureProvider.autoDispose<_Citizens>((ref) async {
  final admin = ref.watch(signedInUserProvider);
  if (admin == null) throw const CitizenModerationFailure();
  final repository = ref.watch(citizenModerationRepositoryProvider);
  final reports = await repository.reports(admin);
  return (
    open: [
      for (final report in reports)
        if (report.open) report,
    ],
    suspended: await repository.suspended(admin),
  );
}, retry: (_, _) => null);

/// Open reports about citizens, and the citizens who are suspended.
class CitizenReportsSection extends ConsumerWidget {
  const CitizenReportsSection({super.key});

  Future<void> _act(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required String confirm,
    required List<String> lines,
    required Future<void> Function(String admin, String reason) action,
    bool suspends = false,
  }) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _ReasonDialog(
        title: title,
        confirm: confirm,
        lines: lines,
        suspends: suspends,
      ),
    );
    final admin = ref.read(signedInUserProvider);
    if (reason == null || admin == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).citizenActionFailed;
    try {
      await action(admin, reason);
    } on CitizenModerationFailure {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
    if (!context.mounted) return;
    ref.invalidate(_citizensProvider);
    ref.invalidate(overviewCountsProvider);
    ref.invalidate(recentActivityProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = ref.watch(_citizensProvider);
    // Read at the tap: building must not need it.
    CitizenModerationRepository repository() =>
        ref.read(citizenModerationRepositoryProvider);
    String named(String? name) => isolated(name ?? text.blockedNoName);
    final quiet = theme.textTheme.bodySmall!.copyWith(
      color: HaqPalette.of(context).mute,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(text.citizenReportsTitle, style: theme.textTheme.titleMedium),
        ...data.when(
          skipLoadingOnRefresh: !data.hasError,
          loading: () => [const LinearProgressIndicator()],
          error: (_, _) => [
            HaqActionNotice(
              message: text.citizenReportsError,
              actionLabel: text.retry,
              onAction: () => ref.invalidate(_citizensProvider),
            ),
          ],
          data: (citizens) => [
            if (citizens.open.isEmpty) Text(text.citizenReportsNone),
            for (final report in citizens.open) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    named(report.citizenName),
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    text.citizenReportedBy(named(report.lawyerName)),
                    style: quiet,
                  ),
                  Text(isolated(report.reason)),
                  if (report.details case final details?)
                    Text(isolatedLines(details)),
                  const SizedBox(height: 9),
                  HaqKeyPair(
                    FilledButton(
                      style: haqKey(context, kind: KeyKind.danger),
                      onPressed: () => _act(
                        context,
                        ref,
                        title: text.citizenSuspend,
                        confirm: text.citizenSuspendConfirm,
                        lines: [
                          text.citizenSuspendWhat,
                          text.citizenSuspendWarning,
                        ],
                        suspends: true,
                        action: (admin, reason) => repository().resolve(
                          admin,
                          report.id,
                          suspend: true,
                          reason: reason,
                        ),
                      ),
                      child: Text(
                        text.citizenSuspend,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => _act(
                        context,
                        ref,
                        title: text.citizenDismiss,
                        confirm: text.citizenConfirm,
                        lines: const [],
                        action: (admin, reason) => repository().resolve(
                          admin,
                          report.id,
                          suspend: false,
                          reason: reason,
                        ),
                      ),
                      child: Text(
                        text.citizenDismiss,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
              if (report != citizens.open.last || citizens.suspended.isNotEmpty)
                const HaqLine(),
            ],
            if (citizens.suspended.isNotEmpty)
              HaqRows([
                for (final person in citizens.suspended)
                  AdminPerson(
                    name: text.citizenSuspendedName(named(person.name)),
                    lines: [isolatedLines(person.reason)],
                    action: HaqSmallButton(
                      text.citizenReinstate,
                      onPressed: () => _act(
                        context,
                        ref,
                        title: text.citizenReinstate,
                        confirm: text.citizenReinstateConfirm,
                        lines: const [],
                        action: (admin, reason) => repository().reinstate(
                          admin,
                          person.userId,
                          reason,
                        ),
                      ),
                    ),
                  ),
              ]),
          ],
        ),
      ],
    );
  }
}

/// Asks for the reason. Pops it when confirmed.
class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    required this.confirm,
    required this.lines,
    required this.suspends,
  });
  final String title;
  final String confirm;
  final List<String> lines;
  final bool suspends;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _reason = TextEditingController();
  bool _missing = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return HaqDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          for (final line in widget.lines) Text(line),
          LabeledField(
            label: text.citizenReason,
            child: TextField(
              controller: _reason,
              maxLength: 1000,
              minLines: 2,
              maxLines: 5,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration(
                errorText: _missing ? text.citizenReasonNeeded : null,
              ),
            ),
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          style: widget.suspends
              ? haqKey(context, kind: KeyKind.danger, size: KeySize.medium)
              : null,
          onPressed: () {
            final reason = _reason.text.trim();
            if (reason.isEmpty) {
              setState(() => _missing = true);
              return;
            }
            Navigator.pop(context, reason);
          },
          child: Text(widget.confirm),
        ),
      ],
    );
  }
}
