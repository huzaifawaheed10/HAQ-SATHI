import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/day_label.dart';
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
    required this.owner,
    required this.onChanged,
  });
  final LawyerWorkItem item;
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
    final muted = texts.bodySmall!.copyWith(color: p.mute);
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
          Icons.history,
          _pick(ur, 'View updates', 'اپڈیٹس دیکھیں'),
          () => actions.showUpdates(context),
        ),
      if (item.voiceNote != null)
        HaqMenuItem(
          Icons.mic_off_outlined,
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
          Icons.mic_none_rounded,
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
          Icons.link_off,
          _pick(ur, 'Stop sharing', 'شیئرنگ روکیں'),
          () => actions.askToStopSharing(context),
          danger: true,
        ),
      // Only a case that was shared has a citizen to name.
      if (item.sharing != CaseSharing.private) ...[
        HaqMenuItem(
          Icons.flag_outlined,
          text.reportPerson,
          () => reportCitizen(context, CaseTarget(item.id)),
          danger: true,
        ),
        HaqMenuItem(
          Icons.block,
          text.block,
          () =>
              blockPerson(context, ref, CaseTarget(item.id), onDone: onChanged),
          danger: true,
        ),
      ],
    ];
    return EntryCard(
      title: isolated(item.title),
      end: hearing == null || !open ? null : _HearingChip(hearing),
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
              end: Text(
                text.voiceNoteShared,
                style: texts.labelMedium!.copyWith(color: p.green),
              ),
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
          if (next != null || item.feeStatus == FeeStatus.unpaid)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (actions != null && next != null)
                  FilledButton.tonal(
                    onPressed: () => actions.askToMove(context, next),
                    child: Text(
                      next == CaseStage.closed
                          ? text.caseClose
                          : text.caseMoveTo(caseStageLabel(next, ur)),
                    ),
                  ),
                if (item.feeStatus == FeeStatus.unpaid)
                  OutlinedButton(
                    onPressed: () => showMarkPaidDialog(
                      context,
                      ref,
                      lawyerId: owner,
                      caseId: item.id,
                      title: item.title,
                      feePaisa: item.feePaisa,
                      onChanged: onChanged,
                    ),
                    child: Text(markPaidLabel(ur)),
                  ),
              ],
            ),
          ...reminderNotices,
        ],
      ),
    );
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
        square: true,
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
    final p = HaqPalette.of(context);
    final bold = Theme.of(context).textTheme.bodySmall!
        .copyWith(fontWeight: FontWeight.w700);
    final known = stage;
    if (known == null) {
      return Text(_pick(ur, 'Stage: $name', 'مرحلہ: $name'), style: bold);
    }
    final label = caseStageLabel(known, ur);
    final position = known.index + 1;
    final count = CaseStage.values.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _pick(
                  ur,
                  'Stage: $label ($position of $count)',
                  'مرحلہ: $label ($position از $count)',
                ),
                style: bold,
              ),
            ),
            Text(
              '${known.progressPercent}%',
              style: bold.copyWith(color: p.green),
            ),
          ],
        ),
        LinearProgressIndicator(
          value: known.progressPercent / 100,
          minHeight: 8,
          borderRadius: BorderRadius.circular(999),
          backgroundColor: p.mint,
          color: p.green,
          semanticsLabel: AppLocalizations.of(context).historyProgress,
        ),
      ],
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
    return EntryCard(
      title: _pick(ur, 'Upcoming hearings', 'آنے والی سماعتیں'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          if (hearings.isEmpty)
            Text(
              _pick(ur, 'No upcoming hearings.', 'کوئی آنے والی سماعت نہیں۔'),
            ),
          for (final hearing in hearings)
            HaqFact(_hearingDay(hearing.at, ur), isolated(hearing.item.title)),
        ],
      ),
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
