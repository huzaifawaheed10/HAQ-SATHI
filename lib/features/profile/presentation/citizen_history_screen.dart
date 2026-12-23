import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../discovery/presentation/discovery_style.dart';
import '../../discovery/presentation/lawyer_directory_provider.dart';
import '../../phone_sharing/presentation/phone_sharing_section.dart';
import '../data/citizen_history_repository.dart';

final citizenHistoryProvider = FutureProvider.autoDispose
    .family<CitizenHistory, String>((ref, owner) {
      if (ref.watch(directoryOwnerProvider) != owner) {
        throw StateError('Account unavailable');
      }
      return ref.watch(citizenHistoryRepositoryProvider).load(owner);
    }, retry: (_, _) => null);

/// History & Case (design frame S10): shared cases, sent requests, saved
/// questions and upcoming hearing dates, as cards in the frame's order.
class CitizenHistoryScreen extends ConsumerWidget {
  const CitizenHistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    final state = ref.watch(citizenHistoryProvider(owner));
    final ur = _isUrdu(context);
    String t(String en, String urdu) => ur ? urdu : en;
    final history = state.isLoading || state.hasError ? null : state.value;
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
      // Profile & Settings opens from this tab's header, where the design
      // shows the user's name.
      header: EntryScreenHeader.neutral(
        title: title,
        pill: null,
        action: TextButton(
          onPressed: () => context.push(citizenProfilePath),
          style: TextButton.styleFrom(
            foregroundColor: HaqPalette.of(context).green,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            // Keep the theme's font and Urdu fallback; set only size and weight.
            textStyle: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          child: Text(AppLocalizations.of(context).myProfile),
        ),
      ),
      bottomNavigationBar: const CitizenDiscoveryNavigation(selectedIndex: 3),
      children: [
        // Every item before the documents note keeps the same 10px gap.
        if (state.isLoading) _gap(const LinearProgressIndicator()),
        if (state.hasError) ...[
          Text(t('Unable to load history.', 'تاریخ لوڈ نہیں ہو سکی۔')),
          _gap(
            TextButton(
              onPressed: () => ref.invalidate(citizenHistoryProvider(owner)),
              // The app's shared label: "Try again", as on the other screens.
              child: Text(AppLocalizations.of(context).retry),
            ),
          ),
        ],
        if (history != null) ...[
          if (history.cases.isEmpty &&
              history.requests.isEmpty &&
              history.questions.isEmpty)
            _gap(
              EntryCard(
                child: Text(t('Nothing here yet.', 'ابھی کوئی اندراج نہیں۔')),
              ),
            ),
          for (final item in history.cases) _gap(_CaseCard(item)),
          for (final item in history.requests)
            _gap(
              _RequestCard(key: ValueKey(item.id), owner: owner, item: item),
            ),
          for (final item in history.questions) _gap(_QuestionCard(item)),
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

/// A field the design shows but the app has no data for yet.
Widget _notConnected(BuildContext context, String label) => Wrap(
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [
    Text('$label: ', style: _muted(context)),
    const HaqNotConnectedNote(),
  ],
);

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
          _notConnected(context, _t(context, 'Lawyer', 'وکیل')),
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
          if (item.withdrawn) ...[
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
        ],
      ),
    );
  }
}

/// The frame's request card. The lawyer's name and the contact actions
/// (call, WhatsApp, sharing a PDF or FIR) have no data or backend yet.
class _RequestCard extends StatelessWidget {
  const _RequestCard({super.key, required this.owner, required this.item});
  final String owner;
  final SentRequest item;

  @override
  Widget build(BuildContext context) {
    final accepted = item.status == 'accepted';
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
          const SizedBox(height: 4),
          _notConnected(context, _t(context, 'Lawyer', 'وکیل')),
          if (accepted) ...[
            _notConnected(
              context,
              _t(
                context,
                'Call, WhatsApp and share a PDF or FIR',
                'کال، واٹس ایپ اور پی ڈی ایف یا ایف آئی آر شیئر کرنا',
              ),
            ),
            PhoneSharingSection(
              userId: owner,
              requestId: item.id,
              withLawyer: true,
            ),
          ],
        ],
      ),
    );
  }
}

/// The frame's "Saved question" card.
class _QuestionCard extends StatelessWidget {
  const _QuestionCard(this.item);
  final SavedQuestion item;

  @override
  Widget build(BuildContext context) {
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _spread(
            Text(
              _t(context, 'Saved question', 'محفوظ سوال'),
              style: _muted(context),
            ),
            Text(
              item.askedAt == null
                  ? ''
                  : _date(context, item.askedAt!, 'dd MMM yyyy'),
              style: _muted(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isolated(item.question),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (item.articleNos.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final number in item.articleNos)
                  _chip(context, _t(context, 'Art. $number', 'آرٹیکل $number')),
              ],
            ),
          ],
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
