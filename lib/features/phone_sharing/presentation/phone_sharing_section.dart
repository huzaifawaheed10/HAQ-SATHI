import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../app/release_view.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../core/platform/external_app.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/supabase_phone_sharing_repository.dart';
import '../domain/phone_sharing.dart';

final phoneSharingProvider = FutureProvider.autoDispose
    .family<PhoneSharing?, ({String userId, String requestId})>(
      (ref, key) => ref
          .watch(phoneSharingRepositoryProvider)
          .load(key.userId, key.requestId),
      retry: (_, _) => null,
    );

/// The part of an accepted request's card where each person can share their
/// own phone number (FR-18), and end the request as long as it has no case.
/// Sharing is off until its owner switches it on. What it shows always comes
/// from the server, so a switch that failed is never shown as done.
class PhoneSharingSection extends ConsumerStatefulWidget {
  const PhoneSharingSection({
    super.key,
    required this.userId,
    required this.requestId,
    required this.withLawyer,
    required this.onEnded,
  });
  final String userId;
  final String requestId;

  /// Whether the other person is the lawyer. Otherwise it is the citizen.
  final bool withLawyer;

  /// Reads the list again after the request has ended, or may have.
  final VoidCallback onEnded;

  @override
  ConsumerState<PhoneSharingSection> createState() =>
      _PhoneSharingSectionState();
}

class _PhoneSharingSectionState extends ConsumerState<PhoneSharingSection>
    with AutomaticKeepAliveClientMixin {
  late final AppLifecycleListener _lifecycle;
  bool _sending = false;
  bool _callFailed = false;

  /// The server refused the switch because one of the two blocked the other.
  bool _blocked = false;

  /// What the last tap asked for. The server's state is compared with it.
  bool? _wanted;

  /// Whether the last tap was to end the request.
  bool _ending = false;

  /// Keeps the card's height, and so the list's position, while scrolling.
  @override
  bool get wantKeepAlive => true;

  FutureProvider<PhoneSharing?> get _provider => phoneSharingProvider((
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

  /// Opens the phone app with the number. The call starts only there.
  Future<void> _call(String number) async {
    setState(() => _callFailed = false);
    var opened = false;
    try {
      opened = await ref.read(externalAppProvider)(
        Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[^0-9+]'), '')),
      );
    } catch (_) {
      // No app for calls; said below.
    }
    if (!opened && mounted) setState(() => _callFailed = true);
  }

  /// Opens the profile with the phone field ready.
  Future<void> _addNumber() async {
    final profile = widget.withLawyer ? citizenProfilePath : lawyerProfilePath;
    await context.push('$profile?field=phone');
    if (mounted) ref.invalidate(_provider);
  }

  Future<void> _share(bool share) async {
    setState(() {
      _callFailed = false;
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(t('End this request?', 'یہ درخواست ختم کریں؟')),
        content: Text(
          widget.withLawyer
              ? t(
                  'Phone numbers are no longer shared on it, and the lawyer can no longer make a case from it. This cannot be undone.',
                  'اس پر فون نمبر مزید شیئر نہیں ہوں گے، اور وکیل اس سے مقدمہ نہیں بنا سکے گا۔ یہ عمل واپس نہیں ہو سکتا۔',
                )
              : t(
                  'Phone numbers are no longer shared on it, and you can no longer make a case from it. This cannot be undone.',
                  'اس پر فون نمبر مزید شیئر نہیں ہوں گے، اور آپ اس سے مقدمہ نہیں بنا سکیں گے۔ یہ عمل واپس نہیں ہو سکتا۔',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(t('End request', 'درخواست ختم کریں')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _callFailed = false;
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
    final ur = isUrduContext(context);
    String t(String en, String urdu) => ur ? urdu : en;
    final state = ref.watch(_provider);
    final waiting = _sending || state.isLoading;
    final failed = !waiting && state.hasError;
    final sharing = failed ? null : state.value;
    // The switch draws its ink on the nearest Material, and the card's colour
    // would cover the one of the page. Each part is read on its own: merged
    // into the card, the number would be read before the card's title.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 24),
            Text(
              t('Phone numbers', 'فون نمبر'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (waiting)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              ),
            if (failed)
              _notice(
                _ending
                    ? t(
                        'Could not confirm whether the request has ended.',
                        'تصدیق نہیں ہو سکی کہ درخواست ختم ہوئی یا نہیں۔',
                      )
                    : _wanted == null
                    ? t(
                        'Phone sharing could not be loaded.',
                        'فون نمبر کی شیئرنگ لوڈ نہیں ہو سکی۔',
                      )
                    : t(
                        'Could not confirm whether your number is shared.',
                        'تصدیق نہیں ہو سکی کہ آپ کا نمبر شیئر ہے یا نہیں۔',
                      ),
                retry: true,
              )
            else if (sharing != null) ...[
              ..._sharing(context, sharing, waiting: waiting),
              ..._endRequest(sharing, waiting: waiting),
            ] else if (!waiting && ref.watch(showUnfinishedProvider))
              const HaqNotConnectedNote(),
          ],
        ),
      ),
    );
  }

  Widget _notice(String message, {bool retry = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: HaqActionNotice(
      message: message,
      actionLabel: retry ? AppLocalizations.of(context).retry : null,
      onAction: () => ref.invalidate(_provider),
    ),
  );

  List<Widget> _endRequest(PhoneSharing sharing, {required bool waiting}) {
    if (!sharing.canEnd) return const [];
    final ur = isUrduContext(context);
    return [
      const SizedBox(height: 8),
      if (_ending && !waiting)
        _notice(
          ur
              ? 'ختم نہیں ہوئی۔ دوبارہ کوشش کریں۔'
              : 'Not ended. Please try again.',
        ),
      OutlinedButton(
        onPressed: waiting ? null : _end,
        child: Text(ur ? 'درخواست ختم کریں' : 'End request'),
      ),
    ];
  }

  List<Widget> _sharing(
    BuildContext context,
    PhoneSharing sharing, {
    required bool waiting,
  }) {
    final ur = isUrduContext(context);
    final withLawyer = widget.withLawyer;
    String t(String en, String urdu) => ur ? urdu : en;
    if (!sharing.canShare) {
      return [
        Text(
          t(
            'Phone numbers cannot be shared on this request now.',
            'اس درخواست پر اس وقت فون نمبر شیئر نہیں کیے جا سکتے۔',
          ),
        ),
      ];
    }
    final wanted = _wanted;
    final other = sharing.otherPhone;
    final label = withLawyer
        ? t("Lawyer's phone number", 'وکیل کا فون نمبر')
        : t("Citizen's phone number", 'شہری کا فون نمبر');
    return [
      if (_blocked) Text(AppLocalizations.of(context).refusedBlocked),
      Text(
        t(
          'Next step: share your number, or call.',
          'اگلا قدم: اپنا نمبر شیئر کریں، یا کال کریں۔',
        ),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      // Hidden until the server has confirmed that it is still shared.
      if (!waiting)
        if (other == null)
          Text('$label: ${t('Not shared', 'شیئر نہیں کیا گیا')}')
        else
          Row(
            children: [
              // One node, high enough to press and hold for copying.
              Expanded(
                child: MergeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: SelectableText('$label:\n${isolated(other)}'),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _call(other),
                icon: const Icon(Icons.call_outlined, size: 18),
                label: Text(t('Call', 'کال کریں')),
              ),
            ],
          ),
      if (_callFailed)
        _notice(
          t(
            'The phone app could not be opened. Dial the number yourself.',
            'فون ایپ نہیں کھل سکی۔ نمبر خود ڈائل کریں۔',
          ),
        ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          withLawyer
              ? t(
                  'Share my phone number with this lawyer',
                  'میرا فون نمبر اس وکیل کے ساتھ شیئر کریں',
                )
              : t(
                  'Share my phone number with this citizen',
                  'میرا فون نمبر اس شہری کے ساتھ شیئر کریں',
                ),
        ),
        value: sharing.sharesPhone,
        // Without a number there is nothing to switch on.
        onChanged: waiting || !(sharing.hasPhone || sharing.sharesPhone)
            ? null
            : _share,
      ),
      if (!sharing.hasPhone) ...[
        Text(
          t(
            'Save your phone number in your profile first.',
            'پہلے اپنی پروفائل میں اپنا فون نمبر محفوظ کریں۔',
          ),
        ),
        OutlinedButton(
          onPressed: _addNumber,
          child: Text(t('Add your phone number', 'اپنا فون نمبر شامل کریں')),
        ),
      ],
      if (!waiting && wanted != null && wanted != sharing.sharesPhone)
        _notice(
          t(
            'Not changed. Please try again.',
            'تبدیل نہیں ہوا۔ دوبارہ کوشش کریں۔',
          ),
        ),
      Text(
        withLawyer
            ? t(
                'Only this lawyer can see it, for this request only. You can switch it off at any time, and it switches off when the request ends. The lawyer may have saved it by then.',
                'صرف یہی وکیل اسے دیکھ سکتا ہے، اور صرف اس درخواست کے لیے۔ آپ اسے کسی بھی وقت بند کر سکتے ہیں، اور درخواست ختم ہونے پر یہ خود بند ہو جاتا ہے۔ ممکن ہے وکیل تب تک اسے محفوظ کر چکا ہو۔',
              )
            : t(
                'Only this citizen can see it, for this request only. You can switch it off at any time, and it switches off when the request ends. The citizen may have saved it by then.',
                'صرف یہی شہری اسے دیکھ سکتا ہے، اور صرف اس درخواست کے لیے۔ آپ اسے کسی بھی وقت بند کر سکتے ہیں، اور درخواست ختم ہونے پر یہ خود بند ہو جاتا ہے۔ ممکن ہے شہری تب تک اسے محفوظ کر چکا ہو۔',
              ),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ];
  }
}
