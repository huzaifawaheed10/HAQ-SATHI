import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/platform/external_app.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../profile/data/supabase_citizen_profile_repository.dart';
import '../../profile/domain/citizen_profile.dart';
import '../../rights/data/bundled_rights_content_repository.dart';
import '../../rights/domain/rights_article.dart';
import '../../rights/domain/rights_search.dart';
import '../../rights/presentation/request_article.dart';
import '../data/consultation_repository.dart';
import 'discovery_style.dart';
import 'lawyer_directory_provider.dart';
import 'lawyer_identity_card.dart';
import 'open_request.dart';
import '../../safety/domain/refusal_text.dart';

/// The saved profile, for the name that goes with a request.
final _profileProvider = FutureProvider.autoDispose
    .family<CitizenProfile, String>(
      (ref, owner) => ref.watch(citizenProfileRepositoryProvider).load(owner),
      retry: (_, _) => null,
    );

final _articlesProvider = FutureProvider.autoDispose<List<RightsArticle>>(
  (ref) => ref.watch(rightsContentRepositoryProvider).articles(),
  // Without articles the form simply offers none.
  retry: (_, _) => null,
);

int _byArticle(String a, String b) {
  int number(String no) => int.parse(RegExp(r'^\d+').stringMatch(no)!);
  final order = number(a).compareTo(number(b));
  return order != 0 ? order : a.compareTo(b);
}

class ConsultationRequestScreen extends ConsumerWidget {
  const ConsultationRequestScreen({
    super.key,
    required this.lawyerId,
    this.lawyerName,
  });
  final String lawyerId;

  /// Public display name, passed as plain text. Null when unknown.
  final String? lawyerName;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    return _RequestForm(
      key: ValueKey((owner, lawyerId)),
      owner: owner,
      lawyerId: lawyerId,
      lawyerName: lawyerName,
    );
  }
}

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm({
    super.key,
    required this.owner,
    required this.lawyerId,
    this.lawyerName,
  });
  final String owner;
  final String lawyerId;
  final String? lawyerName;
  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

/// What stands in the way of a request, and what to do next.
enum _RequestProblem {
  /// Whether an earlier request arrived could not be checked.
  earlierUnknown,
  refused,
  unconfirmed,

  /// The request of an earlier try had arrived, with another text.
  earlierArrived,

  /// The name could not be saved, so nothing was sent.
  nameNotSaved,
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  final description = TextEditingController();

  /// Asked here only when the profile has none.
  final name = TextEditingController();
  String? purpose;
  bool _nameSaved = false;
  bool _callFailed = false;

  /// The articles that go with the request. A person can choose none.
  final chosen = <String>{};
  bool loading = true, busy = false, sent = false;
  _RequestProblem? problem;

  /// The server's rule behind a refusal, when it named one.
  RequestRefusal _refusal = RequestRefusal.other;
  @override
  void initState() {
    super.initState();
    if (ref.read(requestArticleProvider) case final number?) chosen.add(number);
    _restore();
  }

  /// Checks whether an earlier request that had no answer arrived. One that
  /// did not leaves the form free; its key still goes with the next one, so
  /// it cannot arrive twice.
  Future<void> _restore() async {
    final server = ref.read(consultationRepositoryProvider);
    var found = false;
    _RequestProblem? next;
    try {
      final earlier = await server.attempt(widget.owner, widget.lawyerId);
      if (earlier != null) {
        found = await server.reconcile(widget.owner, widget.lawyerId);
      }
    } catch (_) {
      next = _RequestProblem.earlierUnknown;
    }
    if (!mounted) return;
    setState(() {
      loading = false;
      sent = found;
      problem = next;
    });
  }

  void _checkAgain() {
    setState(() {
      loading = true;
      problem = null;
    });
    _restore();
  }

  Future<void> _send() async {
    final ur = isUrduContext(context);
    final text = description.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ur ? 'تفصیل درج کریں۔' : 'Enter a description.'),
        ),
      );
      return;
    }
    setState(() {
      busy = true;
      problem = null;
    });
    final router = GoRouter.of(context);
    final profile = ref.read(_profileProvider(widget.owner)).value;
    if (_needsName(profile)) {
      try {
        await ref
            .read(citizenProfileRepositoryProvider)
            .updateDetails(
              widget.owner,
              displayName: name.text.trim(),
              city: profile!.city,
            );
      } catch (_) {
        if (!mounted) return;
        setState(() {
          busy = false;
          problem = _RequestProblem.nameNotSaved;
        });
        return;
      }
      if (!mounted || ref.read(directoryOwnerProvider) != widget.owner) return;
      _nameSaved = true;
    }
    _RequestProblem? next;
    try {
      final outcome = await ref.read(consultationRepositoryProvider).submit(
        widget.owner,
        widget.lawyerId,
        purpose!,
        text,
        [
          // In the order of the articles, whatever was tapped first.
          ...chosen.toList()..sort(_byArticle),
        ],
      );
      if (outcome == RequestOutcome.earlierArrived) {
        next = _RequestProblem.earlierArrived;
      }
    } on RequestRefused catch (refused) {
      next = _RequestProblem.refused;
      _refusal = refused.reason;
      // The button then offers the open request instead.
      if (refused.reason == RequestRefusal.alreadyOpen) {
        ref.invalidate(
          openRequestProvider((owner: widget.owner, lawyerId: widget.lawyerId)),
        );
      }
    } catch (_) {
      next = _RequestProblem.unconfirmed;
    }
    if (!mounted || ref.read(directoryOwnerProvider) != widget.owner) return;
    setState(() {
      busy = false;
      sent = next == null;
      problem = next;
    });
    if (next != null) return;
    ref.read(requestArticleProvider.notifier).remember(null);
    // The inline "Request sent" text stays as the fallback.
    router.go(
      Uri(
        path: citizenRequestSentPath,
        queryParameters: {
          'purpose': purpose!,
          if (widget.lawyerName != null) 'lawyer': widget.lawyerName!,
        },
      ).toString(),
    );
  }

  bool _needsName(CitizenProfile? profile) =>
      !_nameSaved &&
      profile != null &&
      (profile.displayName?.trim() ?? '').isEmpty;

  Future<void> _call15() async {
    setState(() => _callFailed = false);
    var opened = false;
    try {
      opened = await ref.read(externalAppProvider)(
        Uri(scheme: 'tel', path: '15'),
      );
    } catch (_) {
      // No app for calls; said below.
    }
    if (!opened && mounted) setState(() => _callFailed = true);
  }

  /// The articles that match what is written, and those already chosen.
  List<String> _offered() {
    final articles = ref.watch(_articlesProvider).value ?? const [];
    final matches = description.text.trim().isEmpty
        ? const <RightsArticle>[]
        : searchArticles(articles, description.text).take(3);
    return {...chosen, for (final article in matches) article.no}.toList()
      ..sort(_byArticle);
  }

  Widget _notice(_RequestProblem problem) {
    final ur = isUrduContext(context);
    final text = AppLocalizations.of(context);
    final rule = refusalText(switch (_refusal) {
      RequestRefusal.blocked => 'PT403',
      RequestRefusal.terms => 'PT428',
      RequestRefusal.tooMany => 'PT429',
      _ => null,
    }, text);
    return HaqActionNotice(
      message: switch (problem) {
        _RequestProblem.refused when rule != null => rule,
        _RequestProblem.earlierUnknown =>
          ur
              ? 'معلوم نہیں ہو سکا کہ آپ کی پچھلی درخواست پہنچی یا نہیں۔ کنکشن دیکھیں اور دوبارہ کوشش کریں۔'
              : 'Could not check whether your earlier request arrived. Check your connection and try again.',
        _RequestProblem.refused =>
          ur
              ? 'درخواست نہیں بھیجی گئی۔ ممکن ہے یہ وکیل ابھی درخواستیں نہ لے رہے ہوں۔ آپ کی تحریر موجود ہے۔'
              : 'Not sent. This lawyer may not be taking requests right now. Your text is kept.',
        _RequestProblem.unconfirmed =>
          ur
              ? 'تصدیق نہیں ہو سکی کہ آپ کی درخواست بھیجی گئی۔ آپ کی تحریر موجود ہے۔ کنکشن دیکھیں اور دوبارہ بھیجیں۔ درخواست دو بار نہیں پہنچے گی۔'
              : 'Could not confirm that your request was sent. Your text is kept. Check your connection and send it again. It cannot arrive twice.',
        _RequestProblem.earlierArrived =>
          ur
              ? 'آپ کی پہلی درخواست پہنچ چکی تھی۔ وکیل کو وہی تحریر نظر آتی ہے جو آپ نے پہلے بھیجی تھی۔ یہ تحریر نہیں بھیجی گئی۔'
              : 'Your first request had already arrived. The lawyer sees the text you sent first. This text was not sent.',
        _RequestProblem.nameNotSaved =>
          ur
              ? 'آپ کا نام محفوظ نہیں ہو سکا، اس لیے درخواست نہیں بھیجی گئی۔ دوبارہ کوشش کریں۔'
              : 'Your name could not be saved, so nothing was sent. Please try again.',
      },
      actionLabel: problem == _RequestProblem.earlierUnknown
          ? AppLocalizations.of(context).retry
          : null,
      onAction: _checkAgain,
    );
  }

  @override
  void dispose() {
    description.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    String t(String a, String b) => ur ? b : a;
    final locked =
        loading ||
        busy ||
        sent ||
        problem == _RequestProblem.earlierUnknown ||
        problem == _RequestProblem.earlierArrived;
    final title = t('Send Request', 'درخواست بھیجیں');
    final offered = _offered();
    final profile = ref.watch(_profileProvider(widget.owner));
    final askName = _needsName(profile.value);
    final open =
        !sent &&
        (ref
                .watch(
                  openRequestProvider((
                    owner: widget.owner,
                    lawyerId: widget.lawyerId,
                  )),
                )
                .value ??
            false);
    return UnsavedEntries(
      hasEntries: () =>
          !sent && (purpose != null || description.text.trim().isNotEmpty),
      busy: busy,
      child: EntryPage(
        title: title,
        compactHeader: true,
        brandedAppBar: true,
        header: EntryScreenHeader.neutral(title: title, pill: null),
        bottomNavigationBar: const CitizenDiscoveryNavigation(),
        children: [
          LawyerIdentityCard(
            owner: widget.owner,
            lawyerId: widget.lawyerId,
            fallbackName: widget.lawyerName,
          ),
          const SizedBox(height: 16),
          Text(t('Purpose', 'مقصد')),
          RadioGroup<String>(
            groupValue: purpose,
            onChanged: (v) {
              if (!locked) setState(() => purpose = v);
            },
            child: AbsorbPointer(
              absorbing: locked,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final choice in <(String, String)>[
                    ('emergency', t('Emergency', 'ہنگامی صورتحال')),
                    ('legal_issue', t('Legal issue', 'قانونی مسئلہ')),
                    ('consultation', t('Just a consultation', 'صرف مشاورت')),
                  ])
                    RadioListTile<String>(
                      value: choice.$1,
                      title: Text(choice.$2),
                    ),
                ],
              ),
            ),
          ),
          if (purpose == 'emergency') ...[
            EntryCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t(
                      'A lawyer may not see this for hours. If you are in danger, do not wait.',
                      'ممکن ہے وکیل اسے کئی گھنٹے تک نہ دیکھے۔ اگر آپ خطرے میں ہیں تو انتظار نہ کریں۔',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _call15,
                        icon: const Icon(Icons.call_outlined, size: 18),
                        label: Text(t('Call 15', '15 پر کال کریں')),
                      ),
                      OutlinedButton(
                        onPressed: () => context.push(citizenEmergencyPath),
                        child: Text(t('Emergency Guide', 'ہنگامی رہنمائی')),
                      ),
                    ],
                  ),
                  if (_callFailed)
                    Text(
                      t(
                        'The phone app could not be opened. Dial 15 yourself.',
                        'فون ایپ نہیں کھل سکی۔ خود 15 ڈائل کریں۔',
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          TextField(
            enableIMEPersonalizedLearning: false,
            controller: description,
            enabled: !locked,
            maxLength: 2000,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(labelText: t('Description', 'تفصیل')),
            onChanged: (_) => setState(() {}),
          ),
          if (offered.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(t('Matched rights (optional)', 'متعلقہ حقوق (اختیاری)')),
            Wrap(
              spacing: 8,
              children: [
                for (final number in offered)
                  FilterChip(
                    label: Text(
                      ur ? 'آرٹیکل ${isolated(number)}' : 'Art. $number',
                    ),
                    selected: chosen.contains(number),
                    onSelected: locked
                        ? null
                        : (on) => setState(
                            () =>
                                on ? chosen.add(number) : chosen.remove(number),
                          ),
                  ),
              ],
            ),
          ],
          if (askName) ...[
            const SizedBox(height: 8),
            TextField(
              enableIMEPersonalizedLearning: false,
              controller: name,
              enabled: !locked,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: t('Your name', 'آپ کا نام'),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 12),
          EntryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t(
                    'The lawyer will see your name and city, not your phone number.',
                    'وکیل کو آپ کا نام اور شہر نظر آئے گا، فون نمبر نہیں۔',
                  ),
                ),
                const SizedBox(height: 8),
                // The design has a switch here. A number can be shared only
                // after the lawyer accepts, so the switch is in History.
                Text(
                  t(
                    'It stays hidden unless you choose to share it after the lawyer accepts.',
                    'یہ پوشیدہ رہے گا، جب تک وکیل کے قبول کرنے کے بعد آپ خود اسے شیئر نہ کریں۔',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (loading || busy) const LinearProgressIndicator(),
          if (sent) Text(t('Request sent.', 'درخواست بھیج دی گئی۔')),
          if (problem case final problem?) ...[
            _notice(problem),
            const SizedBox(height: 12),
          ],
          if (open) ...[
            Text(
              t(
                'You already have an open request to this lawyer.',
                'اس وکیل کے پاس آپ کی ایک درخواست پہلے سے کھلی ہے۔',
              ),
            ),
            FilledButton(
              onPressed: () => context.go(citizenHistoryPath),
              child: Text(t('View your request', 'اپنی درخواست دیکھیں')),
            ),
          ] else
            FilledButton(
              onPressed:
                  locked ||
                      purpose == null ||
                      profile.isLoading ||
                      (askName &&
                          (name.text.trim().isEmpty ||
                              !CitizenProfile.validText(name.text.trim())))
                  ? null
                  : _send,
              child: Text(t('Send Request', 'درخواست بھیجیں')),
            ),
          const SizedBox(height: 12),
          NextStepsCard(
            title: t('What happens next', 'آگے کیا ہوگا'),
            steps: [
              t(
                'The lawyer receives your request.',
                'وکیل کو آپ کی درخواست مل جاتی ہے۔',
              ),
              t(
                'If they accept, the request shows as accepted in History.',
                'اگر وکیل قبول کر لے تو تاریخچہ میں درخواست قبول شدہ دکھائی دے گی۔',
              ),
              t(
                'Share documents directly with your lawyer, outside the app.',
                'دستاویزات ایپ سے باہر براہِ راست اپنے وکیل کو دیں۔',
              ),
            ],
          ),
          TextButton(
            onPressed: () => LeaveScope.back(context),
            child: Text(MaterialLocalizations.of(context).backButtonTooltip),
          ),
        ],
      ),
    );
  }
}
