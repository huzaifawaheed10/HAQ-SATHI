import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/day_label.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cases/domain/case_fee.dart';
import '../../cases/domain/case_progress.dart';
import '../../cases/presentation/case_actions.dart';
import '../../cases/presentation/case_reminder.dart';
import '../../cases/presentation/case_voice_note.dart';
import '../../cases/presentation/voice_note_row.dart';
import '../../contacts/presentation/contact_gone.dart';
import '../../safety/domain/safety.dart';
import '../../safety/presentation/safety_buttons.dart';
import '../data/lawyer_work_repository.dart';
import 'next_hearings.dart';

String _pick(bool ur, String en, String urdu) => ur ? urdu : en;

/// A case of the lawyer, as on design frame S04.
class CaseCard extends ConsumerWidget {
  const CaseCard({
    super.key,
    required this.item,
    this.showsHearing = true,
    required this.owner,
    required this.onChanged,
  });
  final LawyerWorkItem item;

  /// Not when the page says it elsewhere.
  final bool showsHearing;
  final String owner;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stage = CaseStage.parse(item.status);
    final open = stage != null && stage != CaseStage.closed;
    final hearing = item.hearingAt;
    return CaseReminder(
      lawyerId: owner,
      caseId: item.id,
      hearingAt: open && (hearing?.isAfter(DateTime.now()) ?? false)
          ? hearing
          : null,
      minutesBefore: item.reminderMinutes,
      onChanged: onChanged,
      builder: (reminder, notices) =>
          _card(context, ref, stage, open: open, reminder: reminder, notices),
    );
  }

  Widget _card(
    BuildContext context,
    WidgetRef ref,
    CaseStage? stage,
    List<Widget> reminderNotices, {
    required bool open,
    required HaqMenuItem? reminder,
  }) {
    final ur = isUrduContext(context);
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final muted = texts.bodyMedium!.copyWith(color: p.mute);
    final shared = item.sharing == CaseSharing.shared;
    final hearing = item.hearingAt;
    final next = stage?.next;
    final actions = stage == null
        ? null
        : CaseActions(
            ref: ref,
            lawyerId: owner,
            caseId: item.id,
            title: item.title,
            stage: stage,
            sharing: item.sharing,
            onChanged: onChanged,
          );
    final details = [
      if (item.clientName case final client?) text.caseClient(isolated(client)),
      if (item.court case final court?) isolated(court),
    ];
    final menu = [
      if (actions != null)
        HaqMenuItem(
          HaqIcons.clock,
          _pick(ur, 'View updates', 'اپڈیٹس دیکھیں'),
          () => actions.showUpdates(context),
        ),
      if (item.voiceNote != null)
        HaqMenuItem(
          HaqIcons.micOff,
          text.voiceNoteMenuRemove,
          () => removeVoiceNote(
            context,
            ref,
            lawyerId: owner,
            caseId: item.id,
            onDone: onChanged,
          ),
        )
      else if (open && shared && !item.contact.isGone)
        HaqMenuItem(
          HaqIcons.mic,
          text.voiceNoteMenuAdd,
          () => addVoiceNote(
            context,
            lawyerId: owner,
            caseId: item.id,
            onDone: onChanged,
          ),
        ),
      ?reminder,
      if (actions != null && shared)
        HaqMenuItem(
          HaqIcons.unlinked,
          _pick(ur, 'Stop sharing', 'شیئرنگ روکیں'),
          () => actions.askToStopSharing(context),
          danger: true,
        ),
      // Only a case that was shared has a citizen to name.
      if (item.sharing != CaseSharing.private) ...[
        HaqMenuItem(
          HaqIcons.flag,
          text.reportPerson,
          () => reportCitizen(context, CaseTarget(item.id)),
          danger: true,
        ),
        HaqMenuItem(
          HaqIcons.block,
          text.block,
          () =>
              blockPerson(context, ref, CaseTarget(item.id), onDone: onChanged),
          danger: true,
        ),
      ],
    ];
    return HaqSection(
      title: isolated(item.title),
      end: hearing == null || !open || !showsHearing
          ? null
          : _HearingChip(hearing),
      menu: menu.isEmpty ? null : HaqMenu(menu),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (details.isNotEmpty) Text(details.join(' · '), style: muted),
          if (item.contact.isGone)
            ContactGoneText(item.contact, withLawyer: false),
          _Stage(item.status, stage),
          if (item.voiceNote case final note?)
            CaseVoiceNote(
              userId: owner,
              note: note,
              label: text.voiceNoteForClient,
              end: HaqChip(text.voiceNoteShared),
            ),
          if (item.feeStatus case final status?)
            CaseFeeLine(paisa: item.feePaisa, status: status),
          if (item.sharing == CaseSharing.stopped)
            Text(
              _pick(
                ur,
                'Sharing was stopped. The client keeps what was shared before.',
                'شیئرنگ روک دی گئی ہے۔ جو پہلے شیئر ہوا وہ موکل کے پاس رہتا ہے۔',
              ),
              style: muted,
            ),
          if (stage == CaseStage.closed)
            Text(
              _pick(
                ur,
                'This case is closed, so no more updates can be added.',
                'یہ مقدمہ بند ہے، اس لیے مزید اپڈیٹ شامل نہیں کی جا سکتی۔',
              ),
              style: muted,
            ),
          if (_keys(context, ref, actions, next) case final keys?)
            Padding(
              // The thickness of the buttons.
              padding: const EdgeInsets.only(bottom: 5),
              child: keys,
            ),
          ...reminderNotices,
        ],
      ),
    );
  }

  /// To the next stage, and that the fee was paid.
  Widget? _keys(
    BuildContext context,
    WidgetRef ref,
    CaseActions? actions,
    CaseStage? next,
  ) {
    final ur = isUrduContext(context);
    final text = AppLocalizations.of(context);
    // "Move to Evidence" fits in one line beside the other one.
    const room = EdgeInsets.symmetric(horizontal: 8);
    final move = actions == null || next == null
        ? null
        : FilledButton(
            style: haqKey(context, kind: KeyKind.main, padding: room),
            onPressed: () => actions.askToMove(context, next),
            child: Text(
              next == CaseStage.closed
                  ? text.caseClose
                  : text.caseMoveTo(caseStageLabel(next, ur)),
              textAlign: TextAlign.center,
            ),
          );
    final paid = item.feeStatus != FeeStatus.unpaid
        ? null
        : OutlinedButton(
            style: haqKey(context, kind: KeyKind.quiet, padding: room),
            onPressed: () => showMarkPaidDialog(
              context,
              ref,
              lawyerId: owner,
              caseId: item.id,
              title: item.title,
              feePaisa: item.feePaisa,
              onChanged: onChanged,
            ),
            child: Text(markPaidLabel(ur), textAlign: TextAlign.center),
          );
    return switch ((move, paid)) {
      (final move?, final paid?) => HaqKeyPair(move, paid),
      _ => move ?? paid,
    };
  }
}

class _HearingChip extends StatelessWidget {
  const _HearingChip(this.at);
  final DateTime at;

  @override
  Widget build(BuildContext context) {
    final (:day, :hour) = dayAndHour(at, AppLocalizations.of(context));
    return Semantics(
      label: _pick(isUrduContext(context), 'Hearing:', 'سماعت:'),
      child: HaqChip(
        '$day $hour',
        tone: at.isAfter(DateTime.now()) ? HaqTone.mint : HaqTone.plain,
      ),
    );
  }
}

/// How far the case is, in words, in percent and as a bar.
class _Stage extends StatelessWidget {
  const _Stage(this.name, this.stage);

  /// What the server calls it, for a stage that the app does not know.
  final String name;
  final CaseStage? stage;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final known = stage;
    if (known == null) {
      return Text(
        _pick(ur, 'Stage: $name', 'مرحلہ: $name'),
        style: Theme.of(context).textTheme.bodyMedium!
            .copyWith(fontWeight: FontWeight.w500),
      );
    }
    final label = caseStageLabel(known, ur);
    final position = known.index + 1;
    final count = CaseStage.values.length;
    return HaqBar(
      label: _pick(
        ur,
        'Stage: $label ($position of $count)',
        'مرحلہ: $label ($position از $count)',
      ),
      value: '${known.progressPercent}%',
      part: known.progressPercent / 100,
    );
  }
}

/// The hearings still to come in open cases, the soonest first. Shared cases
/// are in it too: their dates are the lawyer's own.
class UpcomingHearings extends StatelessWidget {
  const UpcomingHearings({super.key, required this.items});
  final List<LawyerWorkItem> items;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final hearings = hearingsToCome(items, DateTime.now());
    return HaqSection(
      title: _pick(ur, 'Upcoming hearings', 'آنے والی سماعتیں'),
      gap: 4,
      child: hearings.isEmpty
          ? Text(
              _pick(ur, 'No upcoming hearings.', 'کوئی آنے والی سماعت نہیں۔'),
            )
          : HaqRows([
              for (final hearing in hearings)
                HaqFact(
                  _hearingDay(hearing.at, ur),
                  isolated(hearing.item.title),
                ),
            ]),
    );
  }
}

/// "12 Dec · 10:00", with the year when it is far away.
String _hearingDay(DateTime at, bool ur) {
  final far = at.difference(DateTime.now()).inDays > 300;
  final date = DateFormat(far ? 'd MMM yyyy · HH:mm' : 'd MMM · HH:mm')
      .format(at.toLocal());
  return ur ? isolated(date) : date;
}
