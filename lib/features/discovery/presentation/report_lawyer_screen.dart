import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/leave_scope.dart';
import '../data/report_repository.dart';
import 'discovery_style.dart';
import 'lawyer_directory_provider.dart';
import 'lawyer_identity_card.dart';

class ReportLawyerScreen extends ConsumerWidget {
  const ReportLawyerScreen({super.key, required this.lawyerId});
  final String lawyerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(directoryOwnerProvider);
    if (owner == null) return const SizedBox.shrink();
    return _ReportForm(
      key: ValueKey((owner, lawyerId)),
      owner: owner,
      lawyerId: lawyerId,
    );
  }
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({super.key, required this.owner, required this.lawyerId});
  final String owner;
  final String lawyerId;

  @override
  ConsumerState<_ReportForm> createState() => _ReportLawyerScreenState();
}

class _ReportLawyerScreenState extends ConsumerState<_ReportForm> {
  final details = TextEditingController();
  int? reason;
  bool busy = false;
  bool finished = false;
  bool uncertain = false;
  bool confirming = false;
  bool loading = true;
  bool storageFailure = false;
  bool denied = false;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final saved = await ref
          .read(reportAttemptStoreProvider)
          .read(widget.owner, widget.lawyerId);
      if (!mounted) return;
      setState(() {
        finished = saved == 'sent';
        uncertain = saved != null && saved != 'sent';
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        storageFailure = true;
      });
    }
  }

  @override
  void dispose() {
    details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.owner;
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    String t(String en, String urdu) => ur ? urdu : en;
    final choices = [
      t(
        'Asked for money outside the agreed fee',
        'طے شدہ فیس کے علاوہ رقم مانگی',
      ),
      t('Rude or unprofessional', 'غیر پیشہ ورانہ یا نامناسب رویہ'),
      t('Fake or wrong information', 'غلط یا جعلی معلومات'),
      t('Other', 'دیگر'),
    ];
    final reasonLocked =
        loading || storageFailure || busy || finished || uncertain;
    final title = t('Report Lawyer', 'وکیل کی شکایت');
    return UnsavedEntries(
      // A report that was sent, or may have been, is kept as such.
      hasEntries: () =>
          !finished &&
          !uncertain &&
          (reason != null || details.text.trim().isNotEmpty),
      busy: busy,
      child: EntryPage(
        title: title,
        compactHeader: true,
        brandedAppBar: true,
        header: EntryScreenHeader.neutral(title: title, pill: null),
        bottomNavigationBar: const CitizenDiscoveryNavigation(),
        children: [
          LawyerIdentityCard(
            owner: owner,
            lawyerId: widget.lawyerId,
            showCity: true,
          ),
          const SizedBox(height: 16),
          if (loading) const LinearProgressIndicator(semanticsLabel: 'Loading'),
          if (storageFailure)
            Text(
              t(
                'Local storage is unavailable. A report cannot be sent safely.',
                'مقامی ذخیرہ دستیاب نہیں۔ شکایت محفوظ طریقے سے نہیں بھیجی جا سکتی۔',
              ),
            ),
          Text(
            t('Reason', 'وجہ'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          RadioGroup<int>(
            groupValue: reason,
            onChanged: (v) {
              if (!reasonLocked) setState(() => reason = v);
            },
            child: AbsorbPointer(
              absorbing: reasonLocked,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < choices.length; i++)
                    RadioListTile<int>(value: i, title: Text(choices[i])),
                ],
              ),
            ),
          ),
          TextField(
            controller: details,
            enabled:
                !loading && !storageFailure && !busy && !finished && !uncertain,
            maxLength: 4000,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: t('Details (optional)', 'تفصیلات (اختیاری)'),
              hintText: t('What happened?', 'کیا ہوا؟'),
            ),
          ),
          const SizedBox(height: 12),
          EntryCard(
            child: Text(
              t(
                'Your report goes to the admin for review.',
                'آپ کی شکایت جائزے کے لیے منتظم کو بھیجی جائے گی۔',
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (busy) const LinearProgressIndicator(),
          if (finished) Text(t('Report sent.', 'شکایت بھیج دی گئی۔')),
          if (denied)
            Text(
              t(
                'You are not authorized to submit this report.',
                'آپ کو یہ شکایت بھیجنے کی اجازت نہیں۔',
              ),
            ),
          if (uncertain)
            Text(
              t(
                'Submission could not be confirmed. Do not submit it again until its status is checked.',
                'شکایت بھیجنے کی تصدیق نہیں ہو سکی۔ حیثیت معلوم ہونے تک دوبارہ نہ بھیجیں۔',
              ),
            ),
          FilledButton(
            onPressed:
                reason == null ||
                    loading ||
                    storageFailure ||
                    busy ||
                    finished ||
                    uncertain ||
                    confirming
                ? null
                : () async {
                    setState(() => confirming = true);
                    final approved = await showDialog<bool>(
                      context: context,
                      builder: (dialog) => AlertDialog(
                        title: Text(t('Send to Admin?', 'منتظم کو بھیجیں؟')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialog, false),
                            child: Text(
                              MaterialLocalizations.of(dialog)
                                  .cancelButtonLabel,
                            ),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialog, true),
                            child: Text(t('Send', 'بھیجیں')),
                          ),
                        ],
                      ),
                    );
                    if (!mounted) return;
                    setState(() => confirming = false);
                    if (approved != true ||
                        ref.read(directoryOwnerProvider) != owner) {
                      return;
                    }
                    setState(() => busy = true);
                    try {
                      await ref
                          .read(reportAttemptStoreProvider)
                          .write(owner, widget.lawyerId, 'unconfirmed');
                      if (!mounted ||
                          ref.read(directoryOwnerProvider) != owner) {
                        return;
                      }
                      final text = details.text.trim();
                      await ref
                          .read(reportRepositoryProvider)
                          .submit(
                            owner,
                            widget.lawyerId,
                            choices[reason!],
                            text.isEmpty ? null : text,
                          );
                      await ref
                          .read(reportAttemptStoreProvider)
                          .write(owner, widget.lawyerId, 'sent');
                      if (!mounted ||
                          ref.read(directoryOwnerProvider) != owner) {
                        return;
                      }
                      setState(() {
                        busy = false;
                        finished = true;
                      });
                    } on PostgrestException catch (error) {
                      if (!mounted ||
                          ref.read(directoryOwnerProvider) != owner) {
                        return;
                      }
                      setState(() {
                        busy = false;
                        uncertain = true;
                        denied = error.code == '42501';
                      });
                    } catch (_) {
                      if (!mounted ||
                          ref.read(directoryOwnerProvider) != owner) {
                        return;
                      }
                      setState(() {
                        busy = false;
                        uncertain = true;
                      });
                    }
                  },
            child: Text(t('Send to Admin', 'منتظم کو بھیجیں')),
          ),
          const SizedBox(height: 12),
          NextStepsCard(
            title: t('What happens next', 'آگے کیا ہوگا'),
            steps: [
              t(
                'The admin reviews your report.',
                'منتظم آپ کی شکایت کا جائزہ لیتا ہے۔',
              ),
              t(
                'The admin can dismiss it or suspend the lawyer.',
                'منتظم شکایت خارج کر سکتا ہے یا وکیل کو معطل کر سکتا ہے۔',
              ),
            ],
            notConnected: [
              t(
                'Flagging serious or repeated reports',
                'سنگین یا بار بار کی شکایات کو نمایاں کرنا',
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
