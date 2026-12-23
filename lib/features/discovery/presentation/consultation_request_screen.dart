import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/consultation_repository.dart';
import 'discovery_style.dart';
import 'lawyer_directory_provider.dart';
import 'lawyer_identity_card.dart';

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
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  final description = TextEditingController();
  String? purpose;
  bool loading = true, busy = false, sent = false;
  _RequestProblem? problem;
  @override
  void initState() {
    super.initState();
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
    _RequestProblem? next;
    try {
      final outcome = await ref
          .read(consultationRepositoryProvider)
          .submit(widget.owner, widget.lawyerId, purpose!, text);
      if (outcome == RequestOutcome.earlierArrived) {
        next = _RequestProblem.earlierArrived;
      }
    } on RequestRefused {
      next = _RequestProblem.refused;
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

  Widget _notice(_RequestProblem problem) {
    final ur = isUrduContext(context);
    return HaqActionNotice(
      message: switch (problem) {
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
          TextField(
            enableIMEPersonalizedLearning: false,
            controller: description,
            enabled: !locked,
            maxLength: 2000,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(labelText: t('Description', 'تفصیل')),
          ),
          const SizedBox(height: 12),
          EntryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t(
                    'Your phone number will not be shared.',
                    'آپ کا فون نمبر شیئر نہیں کیا جائے گا۔',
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
          FilledButton(
            onPressed: locked || purpose == null ? null : _send,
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
            ],
            notConnected: [
              t(
                'Calling the lawyer, sharing documents and sending more details',
                'وکیل کو کال کرنا، دستاویزات شیئر کرنا اور مزید تفصیل بھیجنا',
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
