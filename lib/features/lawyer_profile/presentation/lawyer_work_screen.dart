import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/lawyer_navigation.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/day_label.dart';
import '../../../core/text/mid_dot.dart';
import '../../../core/text/text_size.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cases/data/phone_hearing_reminders.dart';
import '../../cases/domain/case_progress.dart';
import '../../cases/domain/hearing_reminder.dart';
import '../../cases/presentation/case_reminder.dart';
import '../../cases/presentation/quick_case_update.dart';
import '../../notices/presentation/notices_provider.dart';
import '../../phone_sharing/presentation/request_contact.dart';
import '../data/lawyer_work_repository.dart';
import 'case_card.dart';
import 'free_consultation.dart';
import 'lawyer_profile_controller.dart';
import 'next_hearings.dart';
import 'request_card.dart';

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

  /// After an action on a case the lists stay until the new ones are there, for
  /// an update can be half written. Requests start again.
  void _reload(ProviderOrFamily provider) {
    setState(() => _quiet = widget.cases);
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
    // On Requests the hearings of the next day and the identity card sit above
    // the list. Each part waits for those above it, so that nothing appears
    // late and pushes the rest down.
    final profile = widget.cases
        ? null
        : ref.watch(lawyerProfileControllerProvider);
    final identityLoading = profile is LawyerProfileLoading;
    bool starting(AsyncValue<Object?> value) =>
        value.isLoading && !(_quiet && value.hasValue);
    final waiting = starting(state) || starting(cases) || identityLoading;
    final loaded = items != null && !waiting && (_quiet || !state.hasError);

    final text = AppLocalizations.of(context);
    final none = !widget.cases && loaded && items.isEmpty;
    final known = cases.hasValue && (_quiet || !cases.hasError)
        ? cases.requireValue
        : null;
    return EveryMinute(
      builder: (context, now) {
        final coming = known == null
            ? const <({DateTime at, LawyerWorkItem item})>[]
            : hearingsToCome(known, now);
        // Requests names the hearings of the next day, Cases also later ones.
        final near = [
          for (final hearing in coming)
            if (timeToHearing(hearing.at, now, ur: ur) != null) hearing,
        ];
        return EntryPage(
          title: widget.cases
              ? text.casesTitle
              : _pick(ur, 'Requests', 'درخواستیں'),
          wordmark: !widget.cases && !none,
          head: widget.cases
              ? _casesHead(context, waiting || known == null ? null : coming)
              : none
              ? const PageHead(
                  scene: HeadScene.khyber,
                  sheetAt: 262,
                  object: HeadObject.centered('tray', size: 236, top: 67.6),
                )
              : _requestsHead(context, waiting ? null : near, now),
          long: widget.cases,
          chip: widget.cases
              ? HaqSmallButton(
                  text.casesNew,
                  icon: HaqIcons.plus,
                  // Opened over Cases, so Back returns here instead of closing
                  // the app. A saved case comes back as true and the list is
                  // reloaded.
                  onPressed: () async {
                    final saved = await context.push<bool>(lawyerNewCasePath);
                    if (saved == true && mounted) _reload(provider);
                  },
                )
              : HaqChip(
                  none ? text.requestsNewCount(0) : text.verifiedAdvocate,
                ),
          bell: true,
          onRefresh: () => _refresh(owner),
          bottomNavigationBar: LawyerNavigation(
            selectedIndex: widget.cases ? 1 : 0,
            ur: ur,
          ),
          children: [
            if (!widget.cases) ...[
              if (!waiting && near.length > (none ? 0 : 1)) ...[
                NextHearings(near.skip(none ? 0 : 1).toList(), now: now),
                const HaqLine(),
              ],
              if (loaded && !none && profile is LawyerProfileReady) ...[
                _IdentityCard(profile),
                const HaqLine(),
              ],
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
                child: Text(text.retry),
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
                child: Text(text.retry),
              ),
            ],
            if (loaded)
              if (widget.cases)
                ..._caseSection(items, coming, owner, text, () {
                  if (mounted) _reload(provider);
                })
              else if (none)
                ..._noRequests(text, ur, profile!)
              else
                ..._requestSection(items, owner, text, () {
                  if (mounted) _reload(provider);
                }),
          ],
        );
      },
    );
  }

  /// The hearing of the next 24 hours. [near] is null while the list loads.
  PageHead _requestsHead(
    BuildContext context,
    List<({DateTime at, LawyerWorkItem item})>? near,
    DateTime now,
  ) {
    final ur = isUrduContext(context);
    final next = near?.firstOrNull;
    return PageHead(
      scene: HeadScene.khyber,
      sheetAt: 212,
      object: const HeadObject('clock', size: 164, top: 78.4, end: 10),
      big: near == null
          ? null
          : next == null
          ? AppLocalizations.of(context).requestsYours
          : nextHearingLabel(next.at, now, ur: ur),
      small: next == null ? null : hearingPlace(next.item, ur: ur).join('\n'),
    );
  }

  /// The next hearing of all. [coming] is null while the cases are not known:
  /// nobody may read "No hearing planned" when they only could not be loaded.
  PageHead _casesHead(
    BuildContext context,
    List<({DateTime at, LawyerWorkItem item})>? coming,
  ) {
    final text = AppLocalizations.of(context);
    final next = coming?.firstOrNull;
    String at(DateTime time) {
      final (:day, :hour) = dayAndHour(time, text);
      return isUrduContext(context) ? '$day،\n$hour' : '$day,\n$hour';
    }

    return PageHead(
      scene: HeadScene.khyber,
      sheetAt: 183,
      object: const HeadObject('case_file', size: 153, top: 62.2),
      big: coming == null
          ? null
          : next == null
          ? text.casesNoHearing
          : at(next.at),
      small: next == null ? null : isolated(next.item.title),
    );
  }

  List<Widget> _requestSection(
    List<LawyerWorkItem> items,
    String owner,
    AppLocalizations text,
    VoidCallback onChanged,
  ) {
    int count(_RequestFilter filter) =>
        items.where((item) => _RequestFilter.of(item) == filter).length;
    final shown = [
      for (final item in items)
        if (_RequestFilter.of(item) == _filter) item,
    ];
    return [
      LayoutBuilder(
        builder: (context, box) {
          final labels = {
            _RequestFilter.sent: text.requestsFilterNew(
              count(_RequestFilter.sent),
            ),
            _RequestFilter.accepted: text.requestsFilterAccepted(
              count(_RequestFilter.accepted),
            ),
            _RequestFilter.closed: text.requestsFilterDeclined(
              count(_RequestFilter.closed),
            ),
          };
          final letters = keyLetters(context, KeySize.small);
          final words = [
            for (final label in labels.values)
              textSize(context, label, letters).line,
          ].reduce((a, b) => a + b);
          // Where they only just need a second row, their words come closer to
          // the edges.
          final side = (box.maxWidth - 2 * 8 - words) / 6 - .1;
          return Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final MapEntry(key: filter, value: label) in labels.entries)
                HaqChoice(
                  label: label,
                  side: side < 10 ? 15 : math.min(side, 15),
                  selected: _filter == filter,
                  onSelected: (_) => setState(() => _filter = filter),
                ),
            ],
          );
        },
      ),
      if (shown.isEmpty)
        Text(
          _pick(
            isUrduContext(context),
            'No requests in this list.',
            'اس فہرست میں کوئی درخواست نہیں۔',
          ),
        ),
      for (final item in shown) ...[
        RequestCard(
          key: ValueKey((owner, item.id)),
          owner: owner,
          item: item,
          onChanged: onChanged,
        ),
        const HaqLine(),
      ],
      _tiles(text, [for (final filter in _RequestFilter.values) count(filter)]),
      HaqNote(text.requestsOpenNote),
    ];
  }

  Widget _tiles(AppLocalizations text, List<int> counts) => HaqNumbers([
    for (final (index, label) in [
      text.requestsNew,
      text.requestsAccepted,
      text.requestsDeclined,
    ].indexed)
      HaqMetric(value: '${counts[index]}', label: label),
  ]);

  /// Design frame S21: no request at all, and what helps to get one.
  List<Widget> _noRequests(
    AppLocalizations text,
    bool ur,
    LawyerProfileState profile,
  ) => [
    Padding(
      padding: const EdgeInsets.only(top: 8),
      child: HaqEmptyState(
        title: _pick(ur, 'No requests yet', 'ابھی کوئی درخواست نہیں'),
        body: _pick(
          ur,
          'When a citizen sends you a request, it appears here. Keep your availability on to receive them.',
          'جب کوئی شہری آپ کو درخواست بھیجے گا تو وہ یہاں دکھائی دے گی۔ درخواستیں وصول کرنے کے لیے اپنی دستیابی آن رکھیں۔',
        ),
      ),
    ),
    const HaqLine(),
    if (profile is LawyerProfileReady)
      _Availability(state: profile, proBono: false),
    OutlinedButton(
      onPressed: () => context.go(lawyerProfilePath),
      child: Text(_pick(ur, 'Complete my profile', 'میری پروفائل مکمل کریں')),
    ),
    HaqSection(
      title: text.requestsGetMore,
      child: HaqBullets([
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
      ]),
    ),
    const HaqLine(),
    _tiles(text, const [0, 0, 0]),
  ];

  List<Widget> _caseSection(
    List<LawyerWorkItem> items,
    List<({DateTime at, LawyerWorkItem item})> coming,
    String owner,
    AppLocalizations text,
    VoidCallback onChanged,
  ) => [
    if (items.isEmpty)
      Text(
        _pick(isUrduContext(context), 'No cases yet.', 'ابھی کوئی مقدمہ نہیں۔'),
      ),
    for (final item in items) ...[
      CaseCard(
        key: ValueKey((owner, item.id)),
        item: item,
        // The next hearing of all stands at the top of the page.
        showsHearing: item.id != coming.firstOrNull?.item.id,
        owner: owner,
        onChanged: onChanged,
      ),
      const HaqLine(),
    ],
    if (items.isNotEmpty)
      QuickCaseUpdate(
        key: ValueKey(('update', owner)),
        lawyerId: owner,
        cases: [
          for (final item in items)
            if (CaseStage.parse(item.status) case final stage?
                when stage != CaseStage.closed)
              (id: item.id, title: item.title, sharing: item.sharing),
        ],
        onChanged: onChanged,
      ),
    if (items.isNotEmpty) const HaqLine(),
    UpcomingHearings(items: items),
    HaqNote(text.casesNote),
  ];
}

/// Who the lawyer is to citizens, and the two switches of the design.
class _IdentityCard extends StatelessWidget {
  const _IdentityCard(this.state);
  final LawyerProfileReady state;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    final profile = state.profile;
    final areas = [
      for (final area in profile.chosenPracticeAreas)
        ur ? area.urdu : area.english,
    ];
    final details = [
      if (areas.isNotEmpty) areas.join(midDot),
      if (profile.city case final city?) cityLabel(city, urdu: ur),
    ];
    return HaqSection(
      title: switch (profile.displayName) {
        final name? => ur ? isolated(name) : name,
        null => null,
      },
      gap: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          if (details.isNotEmpty)
            Text(
              details.join(midDot),
              style: Theme.of(context).textTheme.bodyMedium!
                  .copyWith(color: HaqPalette.of(context).mute),
            ),
          _Availability(state: state),
        ],
      ),
    );
  }
}

class _Availability extends ConsumerWidget {
  const _Availability({required this.state, this.proBono = true});
  final LawyerProfileReady state;

  /// Whether the switch for free cases is there too.
  final bool proBono;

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

    final below = [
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
            child: Text(_pick(ur, 'Open my profile', 'میری پروفائل کھولیں')),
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
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HaqSwitchRow(
          label: _pick(
            ur,
            'Available for new requests',
            'نئی درخواستوں کے لیے دستیاب',
          ),
          value: profile.available,
          onChanged: state.busy ? null : setAvailable,
        ),
        if (proBono)
          HaqSwitchRow(
            label: _pick(ur, 'Take free cases (pro bono)', 'مفت مقدمات لیں'),
            value: profile.acceptsProBono,
            onChanged: state.busy
                ? null
                : (on) => ref
                      .read(lawyerProfileControllerProvider.notifier)
                      .setSwitches(state, proBono: on),
          ),
        if (below.isNotEmpty)
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: below),
      ],
    );
  }
}
