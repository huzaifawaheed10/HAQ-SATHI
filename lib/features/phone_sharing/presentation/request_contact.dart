import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_dialog.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/platform/external_app.dart';
import '../../../core/platform/phone_links.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/haq_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/supabase_phone_sharing_repository.dart';
import '../domain/phone_sharing.dart';
import 'end_request.dart';

final phoneSharingProvider = FutureProvider.autoDispose
    .family<PhoneSharing, ({String userId, String requestId})>(
      (ref, key) => ref
          .watch(phoneSharingRepositoryProvider)
          .load(key.userId, key.requestId),
      retry: (_, _) => null,
    );

/// What the two people of an accepted request can do: call and write to each
/// other once a number is shared, share the own number, and end the request as
/// long as it has no case. Sharing is off until its owner switches it on. What
/// is shown always comes from the server, so a switch that failed is never
/// shown as done.
class RequestContact extends ConsumerStatefulWidget {
  const RequestContact({
    super.key,
    required this.userId,
    required this.requestId,
    required this.withLawyer,
    required this.onEnded,
    required this.builder,
  });
  final String userId;
  final String requestId;

  /// Whether the other person is the lawyer. Otherwise it is the citizen.
  final bool withLawyer;

  /// Reads the list again after the request has ended, or may have.
  final VoidCallback onEnded;

  /// Puts the card together: [menu] belongs behind its three dots, and
  /// [contact] are the buttons that call and write.
  final Widget Function(
    BuildContext context,
    List<HaqMenuItem> menu,
    Widget contact,
  )
  builder;

  @override
  ConsumerState<RequestContact> createState() => _RequestContactState();
}

class _RequestContactState extends ConsumerState<RequestContact>
    with AutomaticKeepAliveClientMixin {
  late final AppLifecycleListener _lifecycle;
  bool _sending = false;

  /// What did not open at the last tap, in words.
  String? _notOpened;

  /// The server refused the switch because one of the two blocked the other.
  bool _blocked = false;

  /// What the last tap asked for. The server's state is compared with it.
  bool? _wanted;

  /// Whether the last tap was to end the request.
  bool _ending = false;

  /// Keeps the card's height, and so the list's position, while scrolling.
  @override
  bool get wantKeepAlive => true;

  FutureProvider<PhoneSharing> get _provider => phoneSharingProvider((
    userId: widget.userId,
    requestId: widget.requestId,
  ));

  @override
  void initState() {
    super.initState();
    // The other person may have switched their number off in the meantime.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(_provider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _open(Uri uri, String problem) async {
    setState(() => _notOpened = null);
    var opened = false;
    try {
      opened = await ref.read(externalAppProvider)(uri);
    } catch (_) {
      // No app for it; said below.
    }
    if (!opened && mounted) setState(() => _notOpened = problem);
  }

  /// Opens the profile with the phone field ready.
  Future<void> _addNumber() async {
    final profile = widget.withLawyer ? citizenProfilePath : lawyerProfilePath;
    await context.push('$profile?field=phone');
    if (mounted) ref.invalidate(_provider);
  }

  Future<void> _share() async {
    final text = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => HaqDialog(
        title: Text(text.phoneShareTitle),
        content: Text(
          widget.withLawyer
              ? text.phoneShareLawyerSees
              : text.phoneShareCitizenSees,
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(text.phoneShareYes),
          ),
        ],
      ),
    );
    if (sure == true && mounted) await _switch(true);
  }

  Future<void> _switch(bool share) async {
    setState(() {
      _notOpened = null;
      _sending = true;
      _wanted = share;
      _ending = false;
      _blocked = false;
    });
    try {
      await ref
          .read(phoneSharingRepositoryProvider)
          .setSharing(widget.userId, widget.requestId, share: share);
    } on PostgrestException catch (error) {
      _blocked = error.code == 'PT403';
    } catch (_) {
      // Refused or not answered. The state read below settles it.
    }
    if (!mounted) return;
    ref.invalidate(_provider);
    setState(() => _sending = false);
  }

  Future<void> _end() async {
    final ur = isUrduContext(context);
    String t(String en, String urdu) => ur ? urdu : en;
    final confirmed = await confirmEndRequest(
      context,
      what: widget.withLawyer
          ? t(
              'Phone numbers are no longer shared on it, and the lawyer can no longer make a case from it. This cannot be undone.',
              'اس پر فون نمبر مزید شیئر نہیں ہوں گے، اور وکیل اس سے مقدمہ نہیں بنا سکے گا۔ یہ عمل واپس نہیں ہو سکتا۔',
            )
          : t(
              'Phone numbers are no longer shared on it, and you can no longer make a case from it. This cannot be undone.',
              'اس پر فون نمبر مزید شیئر نہیں ہوں گے، اور آپ اس سے مقدمہ نہیں بنا سکیں گے۔ یہ عمل واپس نہیں ہو سکتا۔',
            ),
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _notOpened = null;
      _sending = true;
      _wanted = null;
      _ending = true;
    });
    try {
      await ref
          .read(phoneSharingRepositoryProvider)
          .end(widget.userId, widget.requestId);
    } catch (_) {
      // Refused or not answered. The state read below settles it.
    }
    if (!mounted) return;
    ref.invalidate(_provider);
    setState(() => _sending = false);
    widget.onEnded();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final text = AppLocalizations.of(context);
    final state = ref.watch(_provider);
    final waiting = _sending || state.isLoading;
    final failed = !waiting && state.hasError;
    final sharing = failed ? null : state.value;
    final parts = [
      if (waiting) const LinearProgressIndicator(),
      if (failed)
        HaqActionNotice(
          message: _ending
              ? text.endUnconfirmed
              : _wanted == null
              ? text.phoneFailed
              : text.phoneUnconfirmed,
          actionLabel: text.retry,
          onAction: () => ref.invalidate(_provider),
        )
      else if (sharing != null)
        ..._contact(context, sharing, waiting: waiting),
    ];
    return widget.builder(
      context,
      waiting || sharing == null ? const [] : _menu(text, sharing),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: parts,
      ),
    );
  }

  List<HaqMenuItem> _menu(AppLocalizations text, PhoneSharing sharing) => [
    // The lawyer has a switch for it on the card.
    if (widget.withLawyer && sharing.canShare)
      if (sharing.sharesPhone)
        HaqMenuItem(HaqIcons.phoneOff, text.phoneStop, () => _switch(false))
      else if (sharing.hasPhone)
        HaqMenuItem(HaqIcons.phoneShared, text.phoneShare, _share)
      else
        HaqMenuItem(HaqIcons.phone, text.phoneAdd, _addNumber),
    if (sharing.canEnd)
      HaqMenuItem(
        HaqIcons.refused,
        endRequestLabel(isUrduContext(context)),
        _end,
        danger: true,
      ),
  ];

  List<Widget> _contact(
    BuildContext context,
    PhoneSharing sharing, {
    required bool waiting,
  }) {
    final text = AppLocalizations.of(context);
    final withLawyer = widget.withLawyer;
    final muted = Theme.of(context).textTheme.bodySmall!
        .copyWith(color: HaqPalette.of(context).mute);
    if (!sharing.canShare) return [Text(text.phoneCannot, style: muted)];
    final other = sharing.otherPhone;
    final chat = other == null ? null : whatsAppLink(other);
    final wanted = _wanted;
    return [
      // Hidden until the server has confirmed that it is still shared.
      if (!waiting)
        if (other == null)
          Text(
            withLawyer ? text.phoneLawyerHidden : text.phoneCitizenHidden,
            style: muted,
          )
        else
          _ContactKeys(
            call: FilledButton.icon(
              onPressed: () =>
                  _open(callLink(other), text.callFailed(isolated(other))),
              icon: const Icon(HaqIcons.phone),
              label: Text(
                withLawyer ? text.callLawyer : text.callCitizen,
                textAlign: TextAlign.center,
              ),
            ),
            write: chat == null
                ? null
                : OutlinedButton.icon(
                    onPressed: () => _open(chat, text.whatsAppFailed),
                    icon: const Icon(HaqIcons.chat),
                    label: Text(text.whatsApp, textAlign: TextAlign.center),
                  ),
          ),
      if (_notOpened case final problem?) HaqActionNotice(message: problem),
      if (!withLawyer) ...[
        HaqSwitchRow(
          label: text.phoneShareCitizen,
          value: sharing.sharesPhone,
          // Without a number there is nothing to switch on.
          onChanged: waiting || !(sharing.hasPhone || sharing.sharesPhone)
              ? null
              : (share) => share ? _share() : _switch(false),
        ),
        if (!sharing.hasPhone)
          LinkedText(text.phoneAddFirst, onTap: [_addNumber]),
      ],
      if (_blocked) Text(text.refusedBlocked),
      if (!waiting && wanted != null && wanted != sharing.sharesPhone)
        HaqActionNotice(message: text.phoneNotChanged),
      if (!waiting && _ending && sharing.canEnd)
        HaqActionNotice(message: text.endNotDone),
    ];
  }
}

/// To call and to write, side by side when both are there.
class _ContactKeys extends StatelessWidget {
  const _ContactKeys({required this.call, required this.write});
  final Widget call;
  final Widget? write;

  @override
  Widget build(BuildContext context) => Padding(
    // The thickness of the buttons.
    padding: const EdgeInsets.only(bottom: 5),
    child: switch (write) {
      final write? => HaqKeyPair(call, write),
      null => SizedBox(width: double.infinity, child: call),
    },
  );
}
