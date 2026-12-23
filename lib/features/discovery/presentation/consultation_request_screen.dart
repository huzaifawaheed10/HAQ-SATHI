import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../app/widgets/feedback_states.dart';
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

class _RequestFormState extends ConsumerState<_RequestForm> {
  final description = TextEditingController();
  String? purpose;
  bool loading = true,
      busy = false,
      sent = false,
      uncertain = false,
      storageFailure = false;
  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final marker = await ref
          .read(consultationRepositoryProvider)
          .attempt(widget.owner, widget.lawyerId);
      if (!mounted) return;
      if (marker != null) {
        final found = await ref
            .read(consultationRepositoryProvider)
            .reconcile(widget.owner, widget.lawyerId);
        if (!mounted) return;
        setState(() {
          loading = false;
          sent = found;
          uncertain = !found;
        });
      } else {
        setState(() {
          loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          uncertain = true;
          storageFailure = true;
        });
      }
    }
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
    final locked = loading || busy || sent || storageFailure;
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
                // The design's switch is left out until the rule for
                // withdrawing a shared number is decided.
                Text(
                  t(
                    'Share my phone number if the lawyer accepts',
                    'اگر وکیل قبول کرے تو میرا فون نمبر شیئر کریں',
                  ),
                ),
                const HaqNotConnectedNote(),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (loading || busy) const LinearProgressIndicator(),
          if (sent) Text(t('Request sent.', 'درخواست بھیج دی گئی۔')),
          if (uncertain)
            Text(
              t(
                'The earlier request is unconfirmed. To retry, enter the same purpose and description. A different request cannot reuse that attempt.',
                'پچھلی درخواست کی تصدیق نہیں ہوئی۔ دوبارہ کوشش کے لیے وہی مقصد اور تفصیل درج کریں۔',
              ),
            ),
          if (storageFailure)
            Text(
              t(
                'The attempt could not be checked. Return later and check history.',
                'درخواست کی جانچ نہیں ہو سکی۔ بعد میں تاریخ دیکھیں۔',
              ),
            ),
          FilledButton(
            onPressed: locked || purpose == null
                ? null
                : () async {
                    final text = description.text.trim();
                    if (text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            t('Enter a description.', 'تفصیل درج کریں۔'),
                          ),
                        ),
                      );
                      return;
                    }
                    setState(() => busy = true);
                    final router = GoRouter.of(context);
                    try {
                      await ref
                          .read(consultationRepositoryProvider)
                          .submit(
                            widget.owner,
                            widget.lawyerId,
                            purpose!,
                            text,
                          );
                      if (!mounted) return;
                      if (ref.read(directoryOwnerProvider) == widget.owner) {
                        setState(() {
                          busy = false;
                          sent = true;
                        });
                        // The inline "Request sent" text stays as the fallback.
                        router.go(
                          Uri(
                            path: citizenRequestSentPath,
                            queryParameters: {
                              'purpose': purpose!,
                              if (widget.lawyerName != null)
                                'lawyer': widget.lawyerName!,
                            },
                          ).toString(),
                        );
                      }
                    } catch (_) {
                      if (mounted &&
                          ref.read(directoryOwnerProvider) == widget.owner) {
                        setState(() {
                          busy = false;
                          uncertain = true;
                        });
                      }
                    }
                  },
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
