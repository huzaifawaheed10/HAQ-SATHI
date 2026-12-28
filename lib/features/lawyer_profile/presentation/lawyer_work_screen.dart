import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/lawyer_navigation.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cases/data/phone_hearing_reminders.dart';
import '../../cases/domain/case_progress.dart';
import '../../cases/domain/hearing_reminder.dart';
import '../../cases/presentation/case_actions.dart';
import '../../cases/presentation/reminder_row.dart';
import '../../contacts/presentation/contact_gone.dart';
import '../../notices/presentation/notices_badge.dart';
import '../../phone_sharing/presentation/request_contact.dart';
import '../data/lawyer_work_repository.dart';
import 'free_consultation.dart';
import 'lawyer_profile_controller.dart';
import 'next_hearings.dart';
import '../../safety/domain/safety.dart';
import '../../safety/presentation/safety_buttons.dart';

final lawyerWorkProvider = FutureProvider.autoDispose
    .family<List<LawyerWorkItem>, ({String owner, bool cases})>((ref, args) {
      final owner = ref.watch(lawyerOwnerProvider);
      if (owner != args.owner) throw StateError('Account unavailable');
      return ref
          .watch(lawyerWorkRepositoryProvider)
          .load(owner!, cases: args.cases);
    }, retry: (_, _) => null);

/// The three lists of requests.
enum _RequestFilter {
  sent,
  accepted,

  /// Nothing is left to do: the lawyer declined, or one side ended it.
  closed;

  static _RequestFilter of(LawyerWorkItem request) => switch (request.status) {
    'sent' => sent,
    'accepted' => accepted,
    _ => closed,
  };
}

String _pick(bool ur, String en, String urdu) => ur ? urdu : en;

String _purposeLabel(bool ur, String raw) => switch (raw) {
  'emergency' => _pick(ur, 'Emergency', 'ہنگامی'),
  'legal_issue' => _pick(ur, 'Legal issue', 'قانونی مسئلہ'),
  'consultation' => _pick(ur, 'Consultation', 'مشاورت'),
  _ => raw,
};

String _requestStatusLabel(bool ur, String raw) => switch (raw) {
  'sent' => _pick(ur, 'New', 'نیا'),
  'accepted' => _pick(ur, 'Accepted', 'قبول شدہ'),
  'declined' => _pick(ur, 'Declined', 'مسترد'),
  'cancelled' => _pick(ur, 'Cancelled', 'منسوخ'),
  _ => raw,
};

class LawyerWorkScreen extends ConsumerStatefulWidget {
  const LawyerWorkScreen({super.key, required this.cases});
  final bool cases;

  @override
  ConsumerState<LawyerWorkScreen> createState() => _LawyerWorkScreenState();
}

class _LawyerWorkScreenState extends ConsumerState<LawyerWorkScreen> {
  _RequestFilter _filter = _RequestFilter.sent;

  /// Loading again after a pull or a return: the lists stay meanwhile, so that
  /// nothing half typed is lost.
  bool _quiet = false;

  Future<void> _refresh(String owner) async {
    setState(() => _quiet = true);
    final shown = lawyerWorkProvider((owner: owner, cases: widget.cases));
    final cases = lawyerWorkProvider((owner: owner, cases: true));
    ref.invalidate(shown);
    if (!widget.cases) {
      ref.invalidate(cases);
      ref.invalidate(phoneSharingProvider);
    }
    try {
      await Future.wait([
        ref.read(shown.future),
        if (!widget.cases) ref.read(cases.future),
      ]);
      if (mounted) setState(() => _quiet = false);
    } catch (_) {
      // Said on the page, above what was loaded before.
    }
  }

  /// After an action the page starts again.
  void _reload(ProviderOrFamily provider) {
    setState(() => _quiet = false);
    ref.invalidate(provider);
  }

  @override
  void initState() {
    super.initState();
    // The other tab may have loaded the cases a while ago, or before a new
    // one was saved.
    final owner = ref.read(lawyerOwnerProvider);
    if (owner == null) return;
    final cases = lawyerWorkProvider((owner: owner, cases: true));
    if (ref.read(cases.exists)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(cases);
      });
    }
  }

  /// The phone keeps the reminders of the cases that were loaded last, also
  /// after a reminder was set on another phone.
  Future<void> _setPhoneReminders(
    List<LawyerWorkItem> cases, {
    required bool ur,
  }) {
    final now = DateTime.now();
    return setPhoneReminders(ref.read(hearingRemindersProvider), [
      for (final item in cases)
        if (CaseStage.parse(item.status) != CaseStage.closed)
          if (reminderTime(
                hearingAt: item.hearingAt,
                minutesBefore: item.reminderMinutes,
                now: now,
              )
              case final at?)
            (caseId: item.id, at: at),
    ], ur: ur);
  }

  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(lawyerOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    final ur = isUrduContext(context);
    final provider = lawyerWorkProvider((owner: owner, cases: widget.cases));
    final state = ref.watch(provider);
    // Requests needs the cases too, for the hearings of the next day.
    final casesProvider = lawyerWorkProvider((owner: owner, cases: true));
    final cases = ref.watch(casesProvider);
    ref.listen(casesProvider, (_, loaded) {
      if (loaded case AsyncData(:final value, isLoading: false)) {
        unawaited(_setPhoneReminders(value, ur: ur));
      }
    });
    if (!widget.cases) {
      listenForNews(ref, owner, () => ref.invalidate(provider));
    }
    final items = state.value;
    final title = _pick(
      ur,
      widget.cases ? 'Cases' : 'Requests',
      widget.cases ? 'مقدمات' : 'درخواستیں',
    );
    // On Requests the hearings of the next day and the identity card sit above
    // the list. Each part waits for those above it, so that nothing appears
    // late and pushes the rest down.
    final identityLoading =
        !widget.cases &&
        ref.watch(lawyerProfileControllerProvider) is LawyerProfileLoading;
    bool starting(AsyncValue<Object?> value) =>
        value.isLoading && !(_quiet && value.hasValue);
    final waiting = starting(state) || starting(cases) || identityLoading;
    final loaded = items != null && !waiting && (_quiet || !state.hasError);

    return EntryPage(
      title: title,
      onRefresh: () => _refresh(owner),
      bottomNavigationBar: LawyerNavigation(
        selectedIndex: widget.cases ? 1 : 0,
        ur: ur,
      ),
      children: [
        if (!widget.cases) ...[
          if (cases.hasValue && (_quiet || !cases.hasError))
            NextHearings(cases: cases.requireValue),
          if (cases.hasValue || cases.hasError) const _IdentityCard(),
        ],
        if (waiting) const LinearProgressIndicator(),
        if (!waiting && state.hasError && !state.isLoading) ...[
          Text(
            _pick(
              ur,
              'Unable to load. Please try again.',
              'فہرست لوڈ نہیں ہو سکی۔ دوبارہ کوشش کریں۔',
            ),
          ),
          OutlinedButton(
            onPressed: () {
              _reload(provider);
              if (cases.hasError) ref.invalidate(casesProvider);
            },
            child: Text(AppLocalizations.of(context).retry),
          ),
        ] else if (!waiting && cases.hasError && !cases.isLoading) ...[
          Text(
            _pick(
              ur,
              'Your next hearings could not be loaded.',
              'آپ کی آنے والی سماعتیں لوڈ نہیں ہو سکیں۔',
            ),
          ),
          OutlinedButton(
            onPressed: () => _reload(casesProvider),
            child: Text(AppLocalizations.of(context).retry),
          ),
          const SizedBox(height: 12),
        ],
        if (loaded)
          if (widget.cases)
            ..._caseSection(
              items,
              owner,
              ur,
              onChanged: () {
                if (mounted) _reload(provider);
              },
            )
          else
            ..._requestSection(items, owner, ur),
        if (widget.cases)
          FilledButton(
            // Opened over Cases, so Back returns here instead of closing the
            // app. A saved case comes back as true and the list is reloaded.
            onPressed: () async {
              final saved = await context.push<bool>(lawyerNewCasePath);
              if (saved == true && mounted) _reload(provider);
            },
            child: Text(_pick(ur, '+ New Case', '+ نیا مقدمہ')),
          ),
      ],
    );
  }

  List<Widget> _requestSection(
    List<LawyerWorkItem> items,
    String owner,
    bool ur,
  ) {
    if (items.isEmpty) return _noRequests(ur);
    List<LawyerWorkItem> list(_RequestFilter filter) => [
      for (final item in items)
        if (_RequestFilter.of(item) == filter) item,
    ];
    final sent = list(_RequestFilter.sent).length;
    final accepted = list(_RequestFilter.accepted).length;
    final closed = list(_RequestFilter.closed).length;
    final shown = list(_filter);
    final filterLabels = {
      _RequestFilter.sent: _pick(ur, 'New ($sent)', 'نیا ($sent)'),
      _RequestFilter.accepted: _pick(
        ur,
        'Accepted ($accepted)',
        'قبول ($accepted)',
      ),
      _RequestFilter.closed: _pick(ur, 'Closed ($closed)', 'بند ($closed)'),
    };
    return [
      SegmentedButton<_RequestFilter>(
        showSelectedIcon: false,
        segments: [
          for (final MapEntry(key: filter, value: label)
              in filterLabels.entries)
            ButtonSegment(
              value: filter,
              label: _SegmentLabel(label, all: filterLabels.values),
            ),
        ],
        selected: {_filter},
        onSelectionChanged: (selection) =>
            setState(() => _filter = selection.first),
      ),
      const SizedBox(height: 8),
      if (shown.isEmpty)
        Text(
          _pick(
            ur,
            'No requests in this list.',
            'اس فہرست میں کوئی درخواست نہیں۔',
          ),
        ),
      // The same 12 px gap between request cards as between case cards.
      for (final (index, item) in shown.indexed) ...[
        if (index > 0) const SizedBox(height: 12),
        _RequestCard(key: ValueKey((owner, item.id)), owner: owner, item: item),
      ],
      const SizedBox(height: 12),
      Text(
        _pick(
          ur,
          '$sent New · $accepted Accepted · $closed Closed',
          '$sent نئی · $accepted قبول · $closed بند',
        ),
      ),
    ];
  }

  /// Zero requests in total: the design's empty state and a read-only
  /// profile checklist. Each row opens the profile; nothing is written here.
  List<Widget> _noRequests(bool ur) => [
    HaqEmptyState(
      icon: Icons.inbox_outlined,
      title: _pick(ur, 'No requests yet', 'ابھی کوئی درخواست نہیں'),
      body: _pick(
        ur,
        'When a citizen sends you a request, it appears here. Keep your availability on to receive them.',
        'جب کوئی شہری آپ کو درخواست بھیجے گا تو وہ یہاں دکھائی دے گی۔ درخواستیں وصول کرنے کے لیے اپنی دستیابی آن رکھیں۔',
      ),
    ),
    const SizedBox(height: 12),
    Text(
      _pick(ur, 'Complete my profile', 'میری پروفائل مکمل کریں'),
      style: Theme.of(context).textTheme.titleMedium,
    ),
    for (final label in [
      _pick(
        ur,
        'Add your office location and hours',
        'دفتر کا مقام اور اوقات شامل کریں',
      ),
      _pick(
        ur,
        'Add practice areas and languages',
        'مشق کے شعبے اور زبانیں شامل کریں',
      ),
      _pick(
        ur,
        'Turn on free cases if you take them',
        'اگر آپ مفت مقدمات لیتے ہیں تو اسے آن کریں',
      ),
    ])
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(lawyerProfilePath),
      ),
  ];

  /// Each block is followed by the 12 px gap this screen leaves below a card
  /// (the Requests empty state), so the last gap sits above "+ New Case".
  List<Widget> _caseSection(
    List<LawyerWorkItem> items,
    String owner,
    bool ur, {
    required VoidCallback onChanged,
  }) => [
    if (items.isEmpty)
      Text(_pick(ur, 'No cases yet.', 'ابھی کوئی مقدمہ نہیں۔')),
    for (final item in items)
      _CaseCard(item: item, owner: owner, onChanged: onChanged),
    _UpcomingHearings(items: items),
  ].expand((block) => [block, const SizedBox(height: 12)]).toList();
}

/// Who the lawyer is to citizens, and the two switches of the design.
class _IdentityCard extends ConsumerWidget {
  const _IdentityCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(lawyerProfileControllerProvider);
    if (state is! LawyerProfileReady) return const SizedBox.shrink();
    final ur = isUrduContext(context);
    final profile = state.profile;
    final areas = [
      for (final area in profile.chosenPracticeAreas)
        ur ? area.urdu : area.english,
    ];
    final details = [
      if (areas.isNotEmpty) areas.join(' · '),
      if (profile.city case final city?) cityLabel(city, urdu: ur),
    ];
    // A 12 px gap below the card, as between the cards on this screen. It
    // goes with the card, so there is no extra space when the card is hidden.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: EntryCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_pick(ur, 'Verified Advocate', 'تصدیق شدہ وکیل')),
            if (profile.displayName case final name?)
              Text(name, style: Theme.of(context).textTheme.titleMedium),
            if (details.isNotEmpty) Text(details.join(' · ')),
            const Divider(height: 24),
            _Availability(state: state),
          ],
        ),
      ),
    );
  }
}

class _Availability extends ConsumerWidget {
  const _Availability({required this.state});
  final LawyerProfileReady state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ur = isUrduContext(context);
    final profile = state.profile;
    // What a citizen needs to see before a lawyer is listed.
    final incomplete =
        (profile.city?.trim().isEmpty ?? true) ||
        profile.practiceAreaIds.isEmpty;
    final missing = [
      if (profile.city?.trim().isEmpty ?? true) _pick(ur, 'city', 'شہر'),
      if (profile.practiceAreaIds.isEmpty) _pick(ur, 'practice area', 'شعبہ'),
      if (profile.consultationFeePaisa == 0)
        _pick(ur, 'consultation fee', 'مشاورتی فیس'),
    ];

    Future<void> setAvailable(bool on) async {
      if (on && incomplete) return;
      if (on &&
          profile.consultationFeePaisa == 0 &&
          !await confirmFreeConsultation(context)) {
        return;
      }
      if (!context.mounted) return;
      await ref
          .read(lawyerProfileControllerProvider.notifier)
          .setSwitches(state, available: on);
    }

    // The switches draw their ripple on it.
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              _pick(
                ur,
                'Available for new requests',
                'نئی درخواستوں کے لیے دستیاب',
              ),
            ),
            value: profile.available,
            onChanged: state.busy ? null : setAvailable,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              _pick(ur, 'Take free cases (pro bono)', 'مفت مقدمات لیں'),
            ),
            value: profile.acceptsProBono,
            onChanged: state.busy
                ? null
                : (on) => ref
                      .read(lawyerProfileControllerProvider.notifier)
                      .setSwitches(state, proBono: on),
          ),
          if (state.busy) const LinearProgressIndicator(),
          if (state.message case final message?
              when message != LawyerProfileMessage.saved)
            Text(
              _pick(
                ur,
                'The change could not be saved. Check your profile.',
                'تبدیلی محفوظ نہیں ہو سکی۔ اپنی پروفائل دیکھیں۔',
              ),
            ),
          if (!profile.available) ...[
            Text(
              _pick(
                ur,
                'Citizens cannot see you yet.',
                'شہری آپ کو ابھی نہیں دیکھ سکتے۔',
              ),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (missing.isNotEmpty) ...[
              Text(
                '${_pick(ur, 'Missing:', 'باقی:')} '
                '${missing.join(_pick(ur, ', ', '، '))}',
              ),
              TextButton(
                onPressed: () => context.go(lawyerProfilePath),
                child: Text(
                  _pick(ur, 'Open my profile', 'میری پروفائل کھولیں'),
                ),
              ),
            ] else
              Text(
                _pick(
                  ur,
                  'Switch on Available to be listed.',
                  'فہرست میں آنے کے لیے دستیابی آن کریں۔',
                ),
              ),
          ],
        ],
      ),
    );
  }
}

String _requestDate(DateTime time, bool ur) {
  final date = DateFormat('d MMM, h:mm a').format(time.toLocal());
  return ur ? isolated(date) : date;
}

class _RequestCard extends ConsumerStatefulWidget {
  const _RequestCard({super.key, required this.owner, required this.item});
  final String owner;
  final LawyerWorkItem item;

  @override
  ConsumerState<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<_RequestCard> {
  bool busy = false;
  bool uncertain = false;

  Future<void> _decide(bool accept) async {
    if (busy || uncertain) return;
    if (!accept && !await _confirmDecline()) return;
    if (!mounted || busy || uncertain) return;
    setState(() => busy = true);
    try {
      await ref
          .read(lawyerWorkRepositoryProvider)
          .decide(widget.owner, widget.item.id, accept);
      if (!mounted) return;
      ref.invalidate(lawyerWorkProvider((owner: widget.owner, cases: false)));
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          uncertain = true;
        });
      }
    }
  }

  Future<bool> _confirmDecline() async {
    final ur = isUrduContext(context);
    return await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(
              _pick(ur, 'Decline this request?', 'اس درخواست سے انکار کریں؟'),
            ),
            content: Text(
              _pick(
                ur,
                'The citizen will be told. This cannot be undone.',
                'شہری کو اطلاع دی جائے گی۔ یہ عمل واپس نہیں ہو سکتا۔',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(_pick(ur, 'Keep it', 'رہنے دیں')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(_pick(ur, 'Decline', 'انکار کریں')),
              ),
            ],
          ),
        ) ??
        false;
  }

  /// The saved case is shown on Cases. Its request stays here.
  Future<void> _makeCase(BuildContext context) async {
    final saved = await context.push<bool>(
      Uri(
        path: lawyerNewCasePath,
        queryParameters: {'request': widget.item.id},
      ).toString(),
    );
    if (saved == true && context.mounted) context.go(lawyerCasesPath);
  }

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final item = widget.item;
    final created = item.createdAt;
    final meta = [
      _requestStatusLabel(ur, item.status),
      if (created != null) _requestDate(created, ur),
    ].join(' · ');
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _purposeLabel(ur, item.title),
            style: theme.textTheme.titleMedium,
          ),
          Text(meta),
          if (item.citizenName != null || item.citizenCity != null)
            Text(
              '${_pick(ur, 'From:', 'از:')} ${[if (item.citizenName case final name?) isolated(name), if (item.citizenCity case final city?) cityLabel(city, urdu: ur)].join(' · ')}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          if (item.body != null && item.body!.trim().isNotEmpty)
            Text(isolatedLines(item.body!)),
          if (item.articles.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              children: [
                for (final article in item.articles)
                  Chip(
                    label: Text(_pick(ur, 'Art. $article', 'آرٹیکل $article')),
                  ),
              ],
            ),
          ],
          if (busy) const LinearProgressIndicator(),
          if (uncertain) ...[
            Text(
              _pick(
                ur,
                'The result could not be confirmed. Reload before trying again.',
                'نتیجے کی تصدیق نہیں ہو سکی۔ دوبارہ کوشش سے پہلے فہرست لوڈ کریں۔',
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(
                lawyerWorkProvider((owner: widget.owner, cases: false)),
              ),
              child: Text(_pick(ur, 'Reload', 'دوبارہ لوڈ کریں')),
            ),
          ] else if (item.status == 'sent')
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: busy ? null : () => _decide(true),
                  child: Text(_pick(ur, 'Accept', 'قبول کریں')),
                ),
                OutlinedButton(
                  onPressed: busy ? null : () => _decide(false),
                  child: Text(_pick(ur, 'Decline', 'انکار کریں')),
                ),
              ],
            )
          else if (item.contact.isGone)
            GoneRequest(
              userId: widget.owner,
              requestId: item.id,
              contact: item.contact,
              withLawyer: false,
              onEnded: () => ref.invalidate(
                lawyerWorkProvider((owner: widget.owner, cases: false)),
              ),
            )
          else if (item.status == 'accepted') ...[
            FilledButton.tonal(
              onPressed: () => _makeCase(context),
              child: Text(
                _pick(
                  ur,
                  'New case from this request',
                  'اس درخواست سے نیا مقدمہ',
                ),
              ),
            ),
            const SizedBox(height: 8),
            RequestContact(
              userId: widget.owner,
              requestId: item.id,
              withLawyer: false,
              onEnded: () => ref.invalidate(
                lawyerWorkProvider((owner: widget.owner, cases: false)),
              ),
              builder: (_, menu, contact) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  contact,
                  for (final entry in menu)
                    OutlinedButton(
                      onPressed: entry.onTap,
                      child: Text(entry.label),
                    ),
                ],
              ),
            ),
          ],
          Wrap(
            spacing: 8,
            children: [
              ReportCitizenButton(target: RequestTarget(item.id)),
              BlockButton(
                target: RequestTarget(item.id),
                onBlocked: () => ref.invalidate(
                  lawyerWorkProvider((owner: widget.owner, cases: false)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CaseCard extends StatelessWidget {
  const _CaseCard({
    required this.item,
    required this.owner,
    required this.onChanged,
  });
  final LawyerWorkItem item;
  final String owner;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final stage = CaseStage.parse(item.status);
    final stageCount = CaseStage.values.length;
    final position = stage == null ? null : stage.index + 1;
    final stageLabel = stage == null ? item.status : caseStageLabel(stage, ur);
    final details = [
      if (item.clientName case final client?) isolated(client),
      if (item.court case final court?) isolated(court),
    ];
    final hearing = item.hearingAt;
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isolated(item.title), style: theme.textTheme.titleMedium),
          if (details.isNotEmpty) Text(details.join(' · ')),
          if (item.contact.isGone)
            ContactGoneText(item.contact, withLawyer: false),
          if (hearing != null)
            Text(
              _pick(
                ur,
                'Hearing: ${caseDateLabel(hearing, ur)}',
                'سماعت: ${caseDateLabel(hearing, ur)}',
              ),
            ),
          Text(
            position == null
                ? _pick(ur, 'Stage: $stageLabel', 'مرحلہ: $stageLabel')
                : _pick(
                    ur,
                    'Stage: $stageLabel ($position of $stageCount)',
                    'مرحلہ: $stageLabel ($position از $stageCount)',
                  ),
          ),
          if (stage != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: LinearProgressIndicator(
                value: stage.progressPercent / 100,
              ),
            ),
            Text(
              _pick(
                ur,
                'Stage-based progress: ${stage.progressPercent}%',
                'مرحلے کی بنیاد پر پیش رفت: ${stage.progressPercent}%',
              ),
            ),
          ],
          if (caseSharingNote(item.sharing, ur) case final note?) Text(note),
          // Only a case that was shared has a citizen to name.
          if (item.sharing != CaseSharing.private)
            Wrap(
              spacing: 8,
              children: [
                ReportCitizenButton(target: CaseTarget(item.id)),
                BlockButton(target: CaseTarget(item.id), onBlocked: onChanged),
              ],
            ),
          if (stage != null)
            CaseActions(
              lawyerId: owner,
              caseId: item.id,
              title: item.title,
              stage: stage,
              sharing: item.sharing,
              feePaisa: item.feePaisa,
              feeStatus: item.feeStatus,
              onChanged: onChanged,
            ),
          if (hearing != null &&
              stage != null &&
              stage != CaseStage.closed &&
              hearing.isAfter(DateTime.now()))
            ReminderRow(
              lawyerId: owner,
              caseId: item.id,
              hearingAt: hearing,
              minutesBefore: item.reminderMinutes,
              onChanged: onChanged,
            ),
        ],
      ),
    );
  }
}

/// The hearings still to come in open cases, the soonest first. Shared cases
/// are in it too: their dates are the lawyer's own.
class _UpcomingHearings extends StatelessWidget {
  const _UpcomingHearings({required this.items});
  final List<LawyerWorkItem> items;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final hearings = hearingsToCome(items, DateTime.now());
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            _pick(ur, 'Upcoming hearings', 'آنے والی سماعتیں'),
            style: theme.textTheme.titleMedium,
          ),
          if (hearings.isEmpty)
            Text(
              _pick(ur, 'No upcoming hearings.', 'کوئی آنے والی سماعت نہیں۔'),
            ),
          for (final hearing in hearings)
            // The title goes below its date when both do not fit on a line.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text(
                  caseDateLabel(hearing.at, ur),
                  style: TextStyle(color: HaqPalette.of(context).mute),
                ),
                Text(
                  isolated(hearing.item.title),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Keeps a segment label on one line, shrinking it to fit. Every label is laid
/// out as wide as the widest one in [all], as on the Admin tabs, so the labels
/// shrink by the same amount and keep one text size.
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text, {required this.all});
  final String text;
  final Iterable<String> all;

  @override
  Widget build(BuildContext context) {
    // The style Text itself would use here, so the widths match its own.
    var style = DefaultTextStyle.of(context).style;
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final locale = Localizations.maybeLocaleOf(context);
    var widest = 0.0;
    for (final label in all) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style, locale: locale),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
        locale: locale,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: widest.ceilToDouble(),
        child: Text(
          text,
          softWrap: false,
          maxLines: 1,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
