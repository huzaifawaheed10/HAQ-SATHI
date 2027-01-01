import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/day_label.dart';
import '../../../core/text/mid_dot.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../contacts/presentation/contact_gone.dart';
import '../../phone_sharing/presentation/request_contact.dart';
import '../../safety/domain/safety.dart';
import '../../safety/presentation/safety_buttons.dart';
import '../data/lawyer_work_repository.dart';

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

/// A citizen's request, as on design frame S03. Its text opens all of it.
class RequestCard extends ConsumerStatefulWidget {
  const RequestCard({
    super.key,
    required this.owner,
    required this.item,
    required this.onChanged,
  });
  final String owner;
  final LawyerWorkItem item;

  /// Reads the list again.
  final VoidCallback onChanged;

  @override
  ConsumerState<RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<RequestCard> {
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
      widget.onChanged();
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
          builder: (dialog) => HaqDialog(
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
              OutlinedButton(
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

  String _name(AppLocalizations text) => switch (widget.item.citizenName) {
    final name? => isolated(name),
    null => text.requestCitizen,
  };

  /// "Today · 10:15 AM".
  String? _when(AppLocalizations text) {
    if (widget.item.createdAt case final at?) {
      final (:day, :hour) = dayAndHour(at, text);
      return '$day$midDot$hour';
    }
    return null;
  }

  /// All of the request: the card shows only the start of its text.
  void _open() {
    final item = widget.item;
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    showHaqSheet(context, _name(text), [
      Text(
        [
          _purposeLabel(ur, item.title),
          if (item.citizenCity case final city?) cityLabel(city, urdu: ur),
          ?_when(text),
        ].join(midDot),
        style: Theme.of(context).textTheme.bodySmall!
            .copyWith(color: HaqPalette.of(context).mute),
      ),
      if (_situation case final words?) Text(isolatedLines(words)),
      if (item.articles.isNotEmpty) _Chips(item, urgent: false),
    ]);
  }

  String? get _situation => switch (widget.item.body?.trim()) {
    null || '' => null,
    final words => words,
  };

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    if (item.status == 'accepted' && !item.contact.isGone) {
      final ur = isUrduContext(context);
      return RequestContact(
        userId: widget.owner,
        requestId: item.id,
        withLawyer: false,
        onEnded: widget.onChanged,
        builder: (context, menu, contact) => _card(menu, [
          contact,
          OutlinedButton(
            onPressed: () => _makeCase(this.context),
            child: Text(
              _pick(
                ur,
                'New case from this request',
                'اس درخواست سے نیا مقدمہ',
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ]),
      );
    }
    return _card(const [], [
      if (item.contact.isGone && item.status == 'accepted')
        GoneRequest(
          userId: widget.owner,
          requestId: item.id,
          contact: item.contact,
          withLawyer: false,
          onEnded: widget.onChanged,
        ),
    ]);
  }

  Widget _card(List<HaqMenuItem> contact, List<Widget> children) {
    final item = widget.item;
    final ur = isUrduContext(context);
    final large = MediaQuery.textScalerOf(context).scale(16) > 21;
    final text = AppLocalizations.of(context);
    final p = HaqPalette.of(context);
    final muted = Theme.of(context).textTheme.bodySmall!
        .copyWith(color: p.mute);
    final closed = item.status != 'sent' && item.status != 'accepted';
    return HaqSection(
      title: _name(text),
      end: closed
          ? HaqChip(_requestStatusLabel(ur, item.status), tone: HaqTone.plain)
          : switch (_when(text)) {
              final time? => Text(time, style: muted),
              null => null,
            },
      menu: HaqMenu([
        ...contact,
        HaqMenuItem(
          HaqIcons.flag,
          text.reportPerson,
          () => reportCitizen(context, RequestTarget(item.id)),
          danger: true,
        ),
        HaqMenuItem(
          HaqIcons.block,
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
          Semantics(
            button: true,
            onTapHint: text.requestOpenIt,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _open,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      if (_situation case final words?)
                        Text(
                          isolatedLines(words),
                          maxLines: large ? null : 5,
                          // Without a number of lines it would leave only one.
                          overflow: large ? null : TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium!
                              .copyWith(color: p.inkSoft),
                        ),
                      _Chips(item),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          if (uncertain) ...[
            Text(
              _pick(
                ur,
                'The result could not be confirmed. Reload before trying again.',
                'نتیجے کی تصدیق نہیں ہو سکی۔ دوبارہ کوشش سے پہلے فہرست لوڈ کریں۔',
              ),
            ),
            OutlinedButton(
              onPressed: widget.onChanged,
              child: Text(_pick(ur, 'Reload', 'دوبارہ لوڈ کریں')),
            ),
          ] else if (item.status == 'sent')
            Padding(
              // The thickness of the buttons.
              padding: const EdgeInsets.only(top: 2, bottom: 5),
              child: HaqKeyPair(
                FilledButton(
                  onPressed: busy ? null : () => _decide(true),
                  child: Text(_pick(ur, 'Accept', 'قبول کریں')),
                ),
                OutlinedButton(
                  onPressed: busy ? null : () => _decide(false),
                  child: Text(_pick(ur, 'Decline', 'انکار کریں')),
                ),
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}

/// What the request is about, and the articles the citizen matched.
class _Chips extends StatelessWidget {
  const _Chips(this.item, {this.urgent = true});
  final LawyerWorkItem item;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final ur = isUrduContext(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (urgent)
          HaqChip(
            _purposeLabel(ur, item.title),
            tone: item.title == 'emergency' ? HaqTone.red : HaqTone.plain,
          ),
        for (final article in item.articles)
          HaqChip(articleChip(article, ur: ur)),
      ],
    );
  }
}
