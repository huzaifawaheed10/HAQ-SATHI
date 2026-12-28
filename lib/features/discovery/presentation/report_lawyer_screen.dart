import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';

import '../../../app/release_view.dart';
import '../../../app/widgets/action_step.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/leave_scope.dart';
import '../data/report_repository.dart';
import 'discovery_style.dart';
import 'lawyer_directory_provider.dart';
import 'lawyer_identity_card.dart';
import '../../safety/domain/refusal_text.dart';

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

  /// The admin has the report: sent just now, or before and not closed yet.
  bool finished = false;

  /// Whether the admin has closed it could not be read.
  bool notChecked = false;
  bool confirming = false;
  bool loading = true;
  bool storageFailure = false;
  bool denied = false;

  /// The server's rule behind a refusal, when it named one.
  String? _code;
  ActionStep step = ActionStep.ready;

  /// How many reports about this lawyer there were before this one.
  int _before = 0;

  static const _unconfirmed = 'unconfirmed';

  @override
  void initState() {
    super.initState();
    _restore();
  }

  /// An earlier report is checked before another one can be sent.
  Future<void> _restore() async {
    final String? saved;
    try {
      saved = await ref
          .read(reportAttemptStoreProvider)
          .read(widget.owner, widget.lawyerId);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loading = false;
        storageFailure = true;
      });
      return;
    }
    if (!mounted) return;
    if (saved == 'sent') return _checkClosed();
    if (saved != null) {
      _before = int.tryParse(saved.split(':').last) ?? 0;
      step = ActionStep.unconfirmed;
      await _check();
      if (!mounted) return;
    }
    setState(() => loading = false);
  }

  /// A report that was sent keeps the form closed until the admin has closed
  /// the report.
  Future<void> _checkClosed() async {
    setState(() {
      loading = true;
      finished = true;
      notChecked = false;
    });
    bool? open;
    try {
      open = await ref
          .read(reportRepositoryProvider)
          .hasOpen(widget.owner, widget.lawyerId);
      if (!open) {
        await ref
            .read(reportAttemptStoreProvider)
            .remove(widget.owner, widget.lawyerId);
      }
    } catch (_) {
      // Without an answer the form stays closed.
    }
    if (!mounted) return;
    setState(() {
      loading = false;
      finished = open ?? true;
      notChecked = open == null;
    });
  }

  /// Reads whether the report arrived. The server holds one more than before
  /// if it did.
  Future<void> _check() async {
    if (!step.mustCheck) return;
    setState(() => step = ActionStep.checking);
    final attempts = ref.read(reportAttemptStoreProvider);
    var next = ActionStep.checkFailed;
    var arrived = false;
    try {
      final now = await ref
          .read(reportRepositoryProvider)
          .count(widget.owner, widget.lawyerId);
      arrived = now > _before;
      if (arrived) {
        await attempts.write(widget.owner, widget.lawyerId, 'sent');
      } else {
        await attempts.remove(widget.owner, widget.lawyerId);
      }
      next = arrived ? ActionStep.ready : ActionStep.checkedNotDone;
    } catch (_) {
      // No answer: sending stays blocked.
    }
    if (!mounted) return;
    setState(() {
      step = next;
      if (arrived) finished = true;
    });
  }

  Future<void> _send(String chosen) async {
    final owner = widget.owner;
    final attempts = ref.read(reportAttemptStoreProvider);
    final server = ref.read(reportRepositoryProvider);
    setState(() {
      step = ActionStep.sending;
      denied = false;
      _code = null;
    });
    var next = ActionStep.notDone;
    var arrived = false, notAllowed = false;
    try {
      _before = await server.count(owner, widget.lawyerId);
      await attempts.write(owner, widget.lawyerId, '$_unconfirmed:$_before');
      if (!mounted || ref.read(directoryOwnerProvider) != owner) return;
      // From here on it may arrive without an answer.
      next = ActionStep.unconfirmed;
      final text = details.text.trim();
      await server.submit(
        owner,
        widget.lawyerId,
        chosen,
        text.isEmpty ? null : text,
      );
      arrived = true;
      next = ActionStep.ready;
      await attempts.write(owner, widget.lawyerId, 'sent');
    } on ReportRefused catch (refusal) {
      next = ActionStep.notDone;
      notAllowed = refusal.notAllowed;
      _code = refusal.code;
      try {
        await attempts.remove(owner, widget.lawyerId);
      } catch (_) {
        // The next visit checks it and finds that nothing arrived.
      }
    } catch (_) {
      // Not sent, or without an answer: [next] says which.
    }
    if (!mounted || ref.read(directoryOwnerProvider) != owner) return;
    setState(() {
      step = next;
      finished = arrived;
      denied = notAllowed;
    });
  }

  Widget? _notice() {
    final ur = isUrduContext(context);
    if (notChecked) {
      return HaqActionNotice(
        message: ur
            ? 'یہ معلوم نہیں ہو سکا کہ منتظم نے یہ شکایت بند کی ہے یا نہیں۔ کنکشن دیکھیں، پھر شکایت دوبارہ چیک کریں۔'
            : 'Could not check whether the admin has closed this report. Check your connection, then check the report again.',
        actionLabel: ur ? 'شکایت چیک کریں' : 'Check report',
        onAction: _checkClosed,
      );
    }
    final message = switch (step) {
      ActionStep.ready || ActionStep.sending || ActionStep.overtaken => null,
      ActionStep.notDone when denied => null,
      ActionStep.notDone
          when refusalText(_code, AppLocalizations.of(context)) != null =>
        refusalText(_code, AppLocalizations.of(context)),
      ActionStep.notDone =>
        ur
            ? 'شکایت نہیں بھیجی گئی۔ آپ کی تحریر موجود ہے۔ دوبارہ کوشش کریں۔'
            : 'Not sent. Your text is kept. Try again.',
      ActionStep.unconfirmed || ActionStep.checking =>
        ur
            ? 'تصدیق نہیں ہو سکی۔ ممکن ہے شکایت بھیجی جا چکی ہو۔ دوبارہ بھیجنے سے پہلے شکایت چیک کریں۔'
            : 'Could not confirm. The report may have been sent. Check it before you send it again.',
      ActionStep.checkFailed =>
        ur
            ? 'اب بھی تصدیق نہیں ہو سکی۔ کنکشن دیکھیں، پھر شکایت دوبارہ چیک کریں۔'
            : 'Still could not confirm. Check your connection, then check the report again.',
      ActionStep.checkedNotDone =>
        ur
            ? 'شکایت نہیں بھیجی گئی۔ یہ منتظم تک نہیں پہنچی، اس لیے آپ دوبارہ بھیج سکتے ہیں۔'
            : 'Not sent. The report did not arrive, so you can send it again.',
    };
    if (message == null) return null;
    final canCheck = step.mustCheck || step == ActionStep.checking;
    return HaqActionNotice(
      message: message,
      actionLabel: canCheck ? (ur ? 'شکایت چیک کریں' : 'Check report') : null,
      onAction: step.mustCheck ? _check : null,
    );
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
    final locked = loading || storageFailure || finished || !step.isOpen;
    final waiting = step.isWaiting;
    final notice = loading ? null : _notice();
    final title = t('Report Lawyer', 'وکیل کی شکایت');
    return UnsavedEntries(
      // A report that was sent, or may have been, is kept as such.
      hasEntries: () =>
          !finished &&
          !step.mustCheck &&
          (reason != null || details.text.trim().isNotEmpty),
      busy: step == ActionStep.sending,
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
              if (!locked) setState(() => reason = v);
            },
            child: AbsorbPointer(
              absorbing: locked,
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
            enableIMEPersonalizedLearning: false,
            controller: details,
            enabled: !locked,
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
          if (waiting) const LinearProgressIndicator(),
          if (finished) Text(t('Report sent.', 'شکایت بھیج دی گئی۔')),
          if (finished && !loading && !notChecked)
            Text(
              t(
                'You can send another report about this lawyer once the admin has closed this one.',
                'جب منتظم یہ شکایت بند کر دے گا تو آپ اس وکیل کی دوسری شکایت بھیج سکیں گے۔',
              ),
            ),
          if (denied)
            Text(
              t(
                'You are not authorized to submit this report.',
                'آپ کو یہ شکایت بھیجنے کی اجازت نہیں۔',
              ),
            ),
          if (notice != null) ...[
            const SizedBox(height: 8),
            notice,
            const SizedBox(height: 12),
          ],
          FilledButton(
            onPressed: reason == null || locked || confirming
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
                    await _send(choices[reason!]);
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
              if (ref.watch(showUnfinishedProvider))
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
