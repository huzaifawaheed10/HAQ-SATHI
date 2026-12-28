import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../contacts/presentation/contact_gone.dart';
import '../../discovery/data/request_follow_up_repository.dart';
import '../../discovery/presentation/discovery_style.dart';
import '../../discovery/presentation/lawyer_directory_provider.dart';
import '../../notices/presentation/notices_button.dart';
import '../../phone_sharing/presentation/phone_sharing_section.dart';
import '../data/citizen_history_repository.dart';
import '../../safety/domain/safety.dart';
import '../../safety/presentation/safety_buttons.dart';

final citizenHistoryProvider = FutureProvider.autoDispose
    .family<CitizenHistory, String>((ref, owner) {
      if (ref.watch(directoryOwnerProvider) != owner) {
        throw StateError('Account unavailable');
      }
      return ref.watch(citizenHistoryRepositoryProvider).load(owner);
    }, retry: (_, _) => null);

/// History & Case (design frame S10): shared cases, sent requests and upcoming
/// hearing dates, as cards in the frame's order. Questions are not saved.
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
    setState(() => _quiet = false);
    ref.invalidate(citizenHistoryProvider(owner));
  }

  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    final state = ref.watch(citizenHistoryProvider(owner));
    listenForNews(
      ref,
      owner,
      () => ref.invalidate(citizenHistoryProvider(owner)),
    );
    final ur = _isUrdu(context);
    String t(String en, String urdu) => ur ? urdu : en;
    final history = _quiet || !(state.isLoading || state.hasError)
        ? state.value
        : null;
    final now = DateTime.now();
    final upcoming = [
      for (final item in history?.cases ?? const <SharedCase>[])
        if (item.hearingAt?.isAfter(now) ?? false) item,
    ]..sort((a, b) => a.hearingAt!.compareTo(b.hearingAt!));
    final title = t('History & Case', 'تاریخ اور مقدمہ');
    return EntryPage(
      title: title,
      compactHeader: true,
      brandedAppBar: true,
      showBackButton: false,
      onRefresh: () => _refresh(owner),
      // Profile & Settings opens from this tab's header, where the design
      // shows the user's name.
      header: EntryScreenHeader.neutral(
        title: title,
        pill: null,
        action: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            NoticesButton(owner: owner),
            Flexible(
              child: TextButton(
                onPressed: () => context.push(citizenProfilePath),
                style: TextButton.styleFrom(
                  foregroundColor: HaqPalette.of(context).green,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  // Keep the theme's font and Urdu fallback; set only size and
                  // weight.
                  textStyle: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                child: Text(AppLocalizations.of(context).myProfile),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CitizenDiscoveryNavigation(selectedIndex: 3),
      children: [
        // Every item before the documents note keeps the same 10px gap.
        if (state.isLoading && history == null)
          _gap(const LinearProgressIndicator()),
        if (state.hasError && !state.isLoading) ...[
          Text(t('Unable to load history.', 'تاریخ لوڈ نہیں ہو سکی۔')),
          _gap(
            TextButton(
              onPressed: () => _reload(owner),
              // The app's shared label: "Try again", as on the other screens.
              child: Text(AppLocalizations.of(context).retry),
            ),
          ),
        ],
        if (history != null) ...[
          if (history.cases.isEmpty && history.requests.isEmpty)
            _gap(
              EntryCard(
                child: Text(t('Nothing here yet.', 'ابھی کوئی اندراج نہیں۔')),
              ),
            ),
          for (final item in history.cases) _gap(_CaseCard(item)),
          for (final item in history.requests)
            _gap(
              _RequestCard(
                key: ValueKey(item.id),
                owner: owner,
                item: item,
                onChanged: () {
                  if (mounted) _reload(owner);
                },
              ),
            ),
          if (upcoming.isNotEmpty) _gap(_UpcomingDatesCard(upcoming)),
        ],
        _gap(const _DocumentsNote()),
        const _MoreHelpCard(),
      ],
    );
  }
}

Widget _gap(Widget child) =>
    Padding(padding: const EdgeInsets.only(bottom: 10), child: child);

bool _isUrdu(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ur';

String _t(BuildContext context, String en, String urdu) =>
    _isUrdu(context) ? urdu : en;

String _date(BuildContext context, DateTime value, String pattern) =>
    DateFormat(
      pattern,
      Localizations.localeOf(context).toString(),
    ).format(value.toLocal());

String _stageLabel(BuildContext context, String raw) => switch (raw) {
  'filed' => _t(context, 'Filed', 'دائر'),
  'hearing' => _t(context, 'Hearing', 'سماعت'),
  'evidence' => _t(context, 'Evidence', 'شہادت'),
  'arguments' => _t(context, 'Arguments', 'دلائل'),
  'judgment' => _t(context, 'Judgment', 'فیصلہ'),
  'closed' => _t(context, 'Closed', 'بند'),
  _ => raw,
};

/// The citizen's view of a request; the lawyer's screen calls "sent" New.
String _statusLabel(BuildContext context, String raw) => switch (raw) {
  'sent' => _t(context, 'Sent', 'بھیجی گئی'),
  'accepted' => _t(context, 'Accepted', 'قبول شدہ'),
  'declined' => _t(context, 'Declined', 'مسترد'),
  'cancelled' => _t(context, 'Cancelled', 'منسوخ'),
  _ => raw,
};

String _purposeLabel(BuildContext context, String raw) => switch (raw) {
  'emergency' => _t(context, 'Emergency', 'ہنگامی'),
  'legal_issue' => _t(context, 'Legal issue', 'قانونی مسئلہ'),
  'consultation' => _t(context, 'Consultation', 'مشاورت'),
  _ => raw,
};

TextStyle? _cardTitle(BuildContext context) => Theme.of(context)
    .textTheme
    .titleSmall
    ?.copyWith(
      fontFamily: 'PlusJakartaSans',
      fontFamilyFallback: const ['NotoNastaliqUrdu'],
      fontWeight: FontWeight.w700,
    );

TextStyle? _muted(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: HaqPalette.of(context).mute);

/// A small status chip: green on mint when [strong], muted otherwise.
Widget _chip(BuildContext context, String label, {bool strong = true}) {
  final p = HaqPalette.of(context);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: strong ? p.mint : Colors.transparent,
      border: strong ? null : Border.all(color: p.line),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: strong ? p.green : p.mute,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Two pieces at the line's start and end that wrap onto two lines when they
/// do not fit (narrow screens, large text, long Urdu month names).
Widget _spread(Widget start, Widget end) => SizedBox(
  width: double.infinity,
  child: Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    runSpacing: 2,
    children: [start, end],
  ),
);

/// The lawyer of a request or a case.
class _LawyerName extends StatelessWidget {
  const _LawyerName(this.name);

  /// See [SentRequest.lawyerName].
  final String? name;

  @override
  Widget build(BuildContext context) => Text(
    '${_t(context, 'Lawyer', 'وکیل')}: ${switch (name) {
      null => _t(context, 'not listed now', 'اس وقت فہرست میں نہیں'),
      '' => _t(context, 'no name given', 'نام درج نہیں'),
      final name => isolated(name),
    }}',
    style: _muted(context),
  );
}

/// The frame's "Live Case Stage Tracker" card.
class _CaseCard extends StatelessWidget {
  const _CaseCard(this.item);
  final SharedCase item;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final progress = item.progressPercent.clamp(0, 100);
    final latest = item.updates.isEmpty ? null : item.updates.first;
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(isolated(item.title), style: _cardTitle(context)),
              ),
              const SizedBox(width: 8),
              _chip(
                context,
                '${_stageLabel(context, item.stage)} · $progress%',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(isolated(item.court), style: _muted(context)),
          if (item.contact.isGone)
            ContactGoneText(item.contact, withLawyer: true)
          else
            _LawyerName(item.lawyerName),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress / 100,
            minHeight: 6,
            borderRadius: BorderRadius.circular(999),
            backgroundColor: p.mint,
            color: p.green,
            semanticsLabel: _t(context, 'Case progress', 'مقدمے کی پیش رفت'),
          ),
          if (latest != null) ...[
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: '${_t(context, 'Latest update', 'تازہ ترین اپڈیٹ')}: ',
                children: [
                  TextSpan(
                    text: isolated('“${latest.body}”'),
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
            if (latest.postedAt != null)
              Text(
                _date(context, latest.postedAt!, 'dd MMM yyyy · HH:mm'),
                style: _muted(context),
              ),
          ],
          // Earlier updates stay readable below the latest one.
          if (item.updates.length > 1) ...[
            const SizedBox(height: 8),
            Text(
              _t(context, 'Earlier updates', 'پچھلی اپڈیٹس'),
              style: _muted(context)?.copyWith(fontWeight: FontWeight.w700),
            ),
            for (final update in item.updates.skip(1))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  update.postedAt == null
                      ? isolated(update.body)
                      : '${_date(context, update.postedAt!, 'dd MMM yyyy')}: ${isolated(update.body)}',
                  style: _muted(context),
                ),
              ),
          ],
          if (item.withdrawn && !item.contact.isGone) ...[
            const SizedBox(height: 8),
            Text(
              _t(
                context,
                'Future sharing withdrawn',
                'آئندہ شیئرنگ واپس لے لی گئی',
              ),
              style: _muted(context),
            ),
          ],
          if (item.id case final id?) BlockButton(target: CaseTarget(id)),
        ],
      ),
    );
  }
}

/// The frame's request card. A shared number can be called from it; documents
/// are given to the lawyer outside the app.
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

  /// What came of the last try to cancel, when it did not work.
  String Function(BuildContext context)? _problem;

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(
          _t(dialog, 'Cancel this request?', 'یہ درخواست منسوخ کریں؟'),
        ),
        content: Text(
          _t(
            dialog,
            'The lawyer will be told. This cannot be undone.',
            'وکیل کو اطلاع دی جائے گی۔ یہ عمل واپس نہیں ہو سکتا۔',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(_t(dialog, 'Keep it', 'رہنے دیں')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(_t(dialog, 'Cancel request', 'درخواست منسوخ کریں')),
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
    } on RequestCancelUnavailable {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = (context) => _t(
          context,
          'Cancelling is not available yet.',
          'درخواست منسوخ کرنا ابھی دستیاب نہیں۔',
        );
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = (context) => _t(
          context,
          'Could not confirm that the request was cancelled. Pull down to check.',
          'تصدیق نہیں ہو سکی کہ درخواست منسوخ ہوئی۔ دیکھنے کے لیے نیچے کھینچیں۔',
        );
      });
      return;
    }
    if (mounted) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.owner;
    final item = widget.item;
    final waiting =
        item.status == 'sent' &&
        item.sentAt != null &&
        DateTime.now().difference(item.sentAt!) >= const Duration(days: 3);
    final accepted = item.status == 'accepted';
    final gone = item.contact.isGone;
    final details = [
      _t(context, 'Request', 'درخواست'),
      if (item.purpose != null) _purposeLabel(context, item.purpose!),
      if (item.sentAt != null) _date(context, item.sentAt!, 'dd MMM yyyy'),
    ].join(' · ');
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(details, style: _muted(context))),
              const SizedBox(width: 8),
              _chip(
                context,
                _statusLabel(context, item.status),
                strong: accepted,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isolated(item.description),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: _cardTitle(context),
          ),
          if (gone)
            GoneRequest(
              userId: owner,
              requestId: item.id,
              contact: item.contact,
              withLawyer: true,
              onEnded: widget.onChanged,
            )
          else ...[
            const SizedBox(height: 4),
            _LawyerName(item.lawyerName),
            if (accepted)
              PhoneSharingSection(
                userId: owner,
                requestId: item.id,
                withLawyer: true,
                onEnded: widget.onChanged,
              ),
          ],
          if (waiting) ...[
            const SizedBox(height: 8),
            Text(
              _t(
                context,
                'No answer after 3 days: you can ask another lawyer.',
                '3 دن سے کوئی جواب نہیں: آپ کسی اور وکیل سے پوچھ سکتے ہیں۔',
              ),
            ),
          ],
          if (waiting || gone)
            TextButton(
              onPressed: () => context.go(lawyerDirectoryPath),
              child: Text(
                _t(context, 'Find another lawyer', 'دوسرا وکیل تلاش کریں'),
              ),
            ),
          if (_busy) const LinearProgressIndicator(),
          if (_problem case final problem?) Text(problem(context)),
          if (item.status == 'sent')
            OutlinedButton(
              onPressed: _busy ? null : _cancel,
              child: Text(_t(context, 'Cancel request', 'درخواست منسوخ کریں')),
            ),
          BlockButton(
            target: RequestTarget(item.id),
            onBlocked: widget.onChanged,
          ),
        ],
      ),
    );
  }
}

/// The frame's "Upcoming dates" card: the next hearing of each shared case.
class _UpcomingDatesCard extends StatelessWidget {
  const _UpcomingDatesCard(this.cases);
  final List<SharedCase> cases;

  @override
  Widget build(BuildContext context) {
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t(context, 'Upcoming dates', 'آنے والی تاریخیں'),
            style: _cardTitle(context),
          ),
          for (final item in cases)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: _spread(
                Text(
                  _date(context, item.hearingAt!, 'd MMM · HH:mm'),
                  style: _muted(context),
                ),
                Text(
                  '${_t(context, 'Hearing', 'سماعت')} · ${isolated(item.title)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The frame's mint note. The app has no document upload or storage.
class _DocumentsNote extends StatelessWidget {
  const _DocumentsNote();

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.mint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _t(
          context,
          'HaqSathi does not store your documents. Keep them with you and share them with your lawyer outside the app.',
          'حق ساتھی آپ کی دستاویزات محفوظ نہیں کرتا۔ انہیں اپنے پاس رکھیں اور ایپ سے باہر اپنے وکیل کو دیں۔',
        ),
        style: TextStyle(color: p.green, fontWeight: FontWeight.w500),
      ),
    );
  }
}

/// The frame's "Need more help?" card; each line opens its tab.
class _MoreHelpCard extends StatelessWidget {
  const _MoreHelpCard();

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    Widget link(String label, String path) => Semantics(
      link: true,
      child: InkWell(
        onTap: () => context.go(path),
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Text(
                '•',
                style: TextStyle(color: p.green, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(label)),
            ],
          ),
        ),
      ),
    );
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t(context, 'Need more help?', 'مزید مدد چاہیے؟'),
            style: _cardTitle(context),
          ),
          link(
            _t(
              context,
              'Ask a new question in Ask Rights',
              'حقوق پوچھیں میں نیا سوال کریں',
            ),
            citizenRightsPath,
          ),
          link(
            _t(
              context,
              'Find another lawyer in the Lawyers tab',
              'وکلاء ٹیب میں دوسرا وکیل تلاش کریں',
            ),
            lawyerDirectoryPath,
          ),
        ],
      ),
    );
  }
}
