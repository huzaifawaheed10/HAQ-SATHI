import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/connectivity/connectivity_status.dart';
import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/platform/share_file.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cases/domain/case_progress.dart' show CaseStage;
import '../../cases/presentation/case_actions.dart' show caseStageLabel;
import '../../contacts/presentation/contact_gone.dart';
import '../../discovery/data/request_follow_up_repository.dart';
import '../../discovery/presentation/discovery_style.dart';
import '../../discovery/presentation/rate_lawyer.dart';
import '../../notices/presentation/notices_badge.dart';
import '../../phone_sharing/presentation/request_contact.dart';
import '../../rights/domain/asked_question.dart';
import '../../rights/presentation/question_keeper.dart';
import '../../safety/domain/safety.dart';
import '../../safety/presentation/safety_buttons.dart';
import '../data/citizen_history_repository.dart';
import 'citizen_profile_controller.dart';

final citizenHistoryProvider = FutureProvider.autoDispose
    .family<CitizenHistory, String>((ref, owner) {
      if (ref.watch(citizenOwnerProvider) != owner) {
        throw StateError('Account unavailable');
      }
      return ref.watch(citizenHistoryRepositoryProvider).load(owner);
    }, retry: (_, _) => null);

/// S10 My Cases & History: the cases a lawyer shared, the requests, the saved
/// questions and the next hearings.
class CitizenHistoryScreen extends ConsumerStatefulWidget {
  const CitizenHistoryScreen({super.key});

  @override
  ConsumerState<CitizenHistoryScreen> createState() =>
      _CitizenHistoryScreenState();
}

class _CitizenHistoryScreenState extends ConsumerState<CitizenHistoryScreen> {
  /// Loading again after a pull or a return: the list stays meanwhile.
  bool _quiet = false;

  Future<void> _refresh(String owner) async {
    setState(() => _quiet = true);
    ref.invalidate(citizenHistoryProvider(owner));
    ref.invalidate(savedQuestionsProvider(owner));
    ref.invalidate(phoneSharingProvider);
    try {
      await ref.read(citizenHistoryProvider(owner).future);
      if (mounted) setState(() => _quiet = false);
    } catch (_) {
      // Said on the page, above what was loaded before.
    }
  }

  /// After an action the page starts again.
  void _reload(String owner) {
    if (!mounted) return;
    setState(() => _quiet = false);
    ref.invalidate(citizenHistoryProvider(owner));
  }

  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(citizenOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    final text = AppLocalizations.of(context);
    final provider = citizenHistoryProvider(owner);
    final state = ref.watch(provider);
    final questions = ref.watch(savedQuestionsProvider(owner));
    listenForNews(ref, owner, () => ref.invalidate(provider));
    ref.listen(onlineStatusProvider, (before, now) {
      if (before?.value != false || now.value != true) return;
      if (ref.read(provider).hasError) _reload(owner);
      ref.invalidate(savedQuestionsProvider(owner));
    });
    final history = _quiet || !(state.isLoading || state.hasError)
        ? state.value
        : null;
    final requests = [...?history?.requests]..sort(_acceptedFirst);
    final now = DateTime.now();
    final upcoming = [
      for (final item in history?.cases ?? const <SharedCase>[])
        if (item.hearingAt?.isAfter(now) ?? false) item,
    ]..sort((a, b) => a.hearingAt!.compareTo(b.hearingAt!));
    final asked = questions.value ?? const <AskedQuestion>[];
    return EntryPage(
      title: text.historyTitle,
      onRefresh: () => _refresh(owner),
      action: _MyProfile(owner),
      bottomNavigationBar: const CitizenDiscoveryNavigation(selectedIndex: 3),
      gap: 10,
      children: [
        if (state.isLoading && history == null) const LinearProgressIndicator(),
        if (state.hasError && !state.isLoading)
          HaqActionNotice(
            message: text.historyFailed,
            actionLabel: text.retry,
            onAction: () => _reload(owner),
          ),
        for (final item in history?.cases ?? const <SharedCase>[])
          _CaseCard(item, onChanged: () => _reload(owner)),
        for (final item in requests)
          _RequestCard(
            key: ValueKey(item.id),
            owner: owner,
            item: item,
            onChanged: () => _reload(owner),
          ),
        if (questions.hasError && !questions.isLoading)
          EntryCard(child: Text(text.questionsFailed)),
        if (asked.isNotEmpty) _Questions(asked),
        if (upcoming.isNotEmpty) _UpcomingDates(upcoming),
        if (history != null &&
            history.cases.isEmpty &&
            requests.isEmpty &&
            questions.hasValue &&
            asked.isEmpty)
          EntryCard(child: Text(text.historyNothing)),
        HaqNote(text.historyDocuments),
        const _MoreHelp(),
      ],
    );
  }
}

/// Accepted requests first, then those that wait for an answer. In each group
/// the newest stays on top.
int _acceptedFirst(SentRequest a, SentRequest b) {
  int place(SentRequest request) => switch (request.status) {
    'accepted' => 0,
    'sent' => 1,
    _ => 2,
  };
  return place(a) - place(b);
}

String _date(BuildContext context, DateTime value, String pattern) =>
    DateFormat(
      pattern,
      Localizations.localeOf(context).toString(),
    ).format(value.toLocal());

/// The lawyer of a request or a case. See [SentRequest.lawyerName].
String _lawyer(AppLocalizations text, String? name) => switch (name) {
  null => text.historyNotListed,
  '' => text.directoryUnnamed,
  final name => isolated(name),
};

TextStyle _muted(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall!
        .copyWith(color: HaqPalette.of(context).mute);

/// The person's name at the end of the bar opens My Profile.
class _MyProfile extends ConsumerWidget {
  const _MyProfile(this.owner);
  final String owner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final name = switch (ref.watch(citizenProfileControllerProvider)) {
      ProfileReady(:final profile) => profile.shortName,
      _ => null,
    };
    return Tooltip(
      message: text.myProfile,
      excludeFromSemantics: name == null,
      child: TextButton(
        onPressed: () => context.push(citizenProfilePath),
        child: Padding(
          // The number stands beside the name, not at the edge of the phone.
          padding: EdgeInsetsDirectional.only(
            end: newNotices(ref, owner) > 0 ? 9 : 0,
          ),
          child: NoticesBadge(
            owner: owner,
            child: Text(
              name == null ? text.myProfile : isolated(name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showSheet(
  BuildContext context,
  String title,
  List<Widget> children,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          ...children,
        ],
      ),
    ),
  ),
);

/// A case that a lawyer shares, with its stage and the latest update.
class _CaseCard extends ConsumerWidget {
  const _CaseCard(this.item, {required this.onChanged});
  final SharedCase item;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final p = HaqPalette.of(context);
    final progress = item.progressPercent.clamp(0, 100);
    final stage = CaseStage.parse(item.stage);
    final latest = item.updates.firstOrNull;
    final menu = [
      if (latest != null)
        HaqMenuItem(
          Icons.history,
          text.historyUpdates,
          () => _showSheet(context, text.historyUpdates, [
            for (final update in item.updates)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (update.postedAt case final at?)
                    Text(
                      _date(context, at, 'dd MMM yyyy · HH:mm'),
                      style: _muted(context),
                    ),
                  Text(isolated(update.body)),
                ],
              ),
          ]),
        ),
      if (item.id case final id?)
        HaqMenuItem(
          Icons.block,
          text.block,
          () => blockPerson(context, ref, CaseTarget(id), onDone: onChanged),
          danger: true,
        ),
    ];
    return EntryCard(
      title: isolated(item.title),
      end: HaqChip(
        '${stage == null ? item.stage : caseStageLabel(stage, isUrduContext(context))} · $progress%',
        square: true,
      ),
      menu: menu.isEmpty ? null : HaqMenu(menu),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            item.contact.isGone
                ? isolated(item.court)
                : '${_lawyer(text, item.lawyerName)} · ${isolated(item.court)}',
            style: _muted(context),
          ),
          LinearProgressIndicator(
            value: progress / 100,
            minHeight: 6,
            borderRadius: BorderRadius.circular(999),
            backgroundColor: p.mint,
            color: p.green,
            semanticsLabel: text.historyProgress,
          ),
          if (latest != null)
            Text.rich(
              TextSpan(
                text: '${text.historyLatest} ',
                children: [
                  TextSpan(
                    text: isolated('“${latest.body}”'),
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
              style: texts.bodySmall,
            ),
          if (item.contact.isGone)
            ContactGoneText(item.contact, withLawyer: true)
          else if (item.withdrawn)
            Text(text.historyNotShared, style: _muted(context)),
        ],
      ),
    );
  }
}

/// A request that the citizen sent. Once it is accepted, the lawyer can be
/// called and written to from it.
class _RequestCard extends ConsumerStatefulWidget {
  const _RequestCard({
    super.key,
    required this.owner,
    required this.item,
    required this.onChanged,
  });
  final String owner;
  final SentRequest item;
  final VoidCallback onChanged;

  @override
  ConsumerState<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<_RequestCard> {
  bool _busy = false;

  /// What did not work at the last tap, in words.
  String? _problem;

  Future<void> _cancel() async {
    final text = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(text.requestCancelTitle),
        content: Text(text.requestCancelWhat),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(text.requestCancelKeep),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(text.requestCancel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(requestFollowUpRepositoryProvider)
          .cancel(widget.owner, widget.item.id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = text.requestCancelFailed;
      });
      return;
    }
    if (mounted) widget.onChanged();
  }

  /// The person chooses the file and the app; HaqSathi only passes it on.
  Future<void> _shareFile() async {
    final text = AppLocalizations.of(context);
    setState(() => _problem = null);
    try {
      await ref.read(shareSheetProvider).shareFile(text.shareFile);
    } on ShareUnavailable {
      if (mounted) setState(() => _problem = text.shareFileFailed);
    }
  }

  Future<void> _rate() async {
    final saved = await rateLawyer(
      context,
      owner: widget.owner,
      requestId: widget.item.id,
    );
    if (saved && mounted) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final item = widget.item;
    final accepted = item.status == 'accepted';
    final gone = item.contact.isGone;
    if (accepted && !gone) {
      return RequestContact(
        userId: widget.owner,
        requestId: item.id,
        withLawyer: true,
        onEnded: widget.onChanged,
        builder: (context, menu, contact) => _card(text, menu, [
          contact,
          OutlinedButton(
            onPressed: _shareFile,
            child: Text(text.shareFile, textAlign: TextAlign.center),
          ),
        ]),
      );
    }
    final waiting =
        item.status == 'sent' &&
        item.sentAt != null &&
        DateTime.now().difference(item.sentAt!) >= const Duration(days: 3);
    return _card(text, const [], [
      ..._asked(text, lines: 5),
      if (gone)
        GoneRequest(
          userId: widget.owner,
          requestId: item.id,
          contact: item.contact,
          withLawyer: true,
          onEnded: widget.onChanged,
        ),
      if (waiting) Text(text.requestWaiting),
      if (waiting || gone)
        OutlinedButton(
          onPressed: () => context.go(lawyerDirectoryPath),
          child: Text(text.requestFindOther),
        ),
    ]);
  }

  /// What the citizen wrote, and when.
  List<Widget> _asked(AppLocalizations text, {int? lines}) {
    final item = widget.item;
    return [
      Text(
        [
          if (item.purpose case final purpose?)
            switch (purpose) {
              'emergency' => text.purposeEmergency,
              'legal_issue' => text.purposeLegalIssue,
              'consultation' => text.purposeConsultation,
              _ => purpose,
            },
          if (item.sentAt case final at?) _date(context, at, 'dd MMM yyyy'),
        ].join(' · '),
        style: _muted(context),
      ),
      Text(
        isolated(item.description),
        maxLines: lines,
        overflow: lines == null ? null : TextOverflow.ellipsis,
      ),
    ];
  }

  Widget _card(
    AppLocalizations text,
    List<HaqMenuItem> contact,
    List<Widget> children,
  ) {
    final item = widget.item;
    final accepted = item.status == 'accepted';
    return EntryCard(
      title: item.contact.isGone && (item.lawyerName ?? '').isEmpty
          ? text.lawyerChoice
          : _lawyer(text, item.lawyerName),
      end: HaqChip(switch (item.status) {
        'sent' => text.sentChip,
        'accepted' => text.statusAccepted,
        'declined' => text.statusDeclined,
        'cancelled' => text.statusCancelled,
        final other => other,
      }, tone: accepted ? HaqTone.mint : HaqTone.plain),
      menu: HaqMenu([
        if (accepted && !item.contact.isGone)
          HaqMenuItem(
            Icons.description_outlined,
            text.requestMine,
            () => _showSheet(context, text.requestMine, _asked(text)),
          ),
        if (item.wasAccepted && item.stars == null && !item.contact.isGone)
          HaqMenuItem(Icons.star_outline_rounded, text.rateLawyer, _rate),
        ...contact,
        if (item.status == 'sent' && !_busy)
          HaqMenuItem(
            Icons.cancel_outlined,
            text.requestCancel,
            _cancel,
            danger: true,
          ),
        HaqMenuItem(
          Icons.block,
          text.block,
          () => blockPerson(
            context,
            ref,
            RequestTarget(item.id),
            onDone: widget.onChanged,
          ),
          danger: true,
        ),
      ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          ...children,
          if (_busy) const LinearProgressIndicator(),
          if (_problem case final problem?) HaqActionNotice(message: problem),
        ],
      ),
    );
  }
}

/// The saved questions, the newest first. More than three open on request.
class _Questions extends StatefulWidget {
  const _Questions(this.questions);
  final List<AskedQuestion> questions;

  @override
  State<_Questions> createState() => _QuestionsState();
}

class _QuestionsState extends State<_Questions> {
  static const _few = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final questions = widget.questions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final question in _all ? questions : questions.take(_few))
          _QuestionCard(question),
        if (!_all && questions.length > _few)
          OutlinedButton(
            onPressed: () => setState(() => _all = true),
            child: Text(text.questionsAll(questions.length)),
          ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard(this.question);
  final AskedQuestion question;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final muted = _muted(context);
    return MergeSemantics(
      child: EntryCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            Row(
              children: [
                Expanded(child: Text(text.questionSaved, style: muted)),
                Text(
                  _date(context, question.askedAt, 'dd MMM yyyy'),
                  style: muted,
                ),
              ],
            ),
            Text(
              isolated(question.text),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (question.waits) Text(text.questionWaits, style: muted),
            if (question.articles.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final article in question.articles)
                    HaqChip(articleChip(article, ur: ur), square: true),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// The next hearing of each shared case.
class _UpcomingDates extends StatelessWidget {
  const _UpcomingDates(this.cases);
  final List<SharedCase> cases;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    return EntryCard(
      title: text.historyDates,
      child: Column(
        spacing: 4,
        children: [
          for (final item in cases)
            HaqFact(
              _date(context, item.hearingAt!, 'd MMM · HH:mm'),
              text.historyHearing(isolated(item.title)),
            ),
        ],
      ),
    );
  }
}

class _MoreHelp extends StatelessWidget {
  const _MoreHelp();

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyMedium!;
    final green = style.copyWith(
      color: HaqPalette.of(context).green,
      fontWeight: FontWeight.w700,
    );
    Widget line(String words, String path) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        ExcludeSemantics(child: Text('•', style: green)),
        Expanded(
          child: LinkedText(
            words,
            onTap: [() => context.go(path)],
            style: style,
          ),
        ),
      ],
    );
    return EntryCard(
      title: text.historyHelp,
      child: Column(
        spacing: 4,
        children: [
          line(text.historyHelpAsk, citizenRightsPath),
          line(text.historyHelpLawyer, lawyerDirectoryPath),
        ],
      ),
    );
  }
}
