import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/lawyer_navigation.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../../../core/platform/voice.dart';
import '../data/case_progress_repository.dart';
import '../data/lawyer_case_repository.dart';
import '../data/phone_hearing_reminders.dart';
import '../data/voice_note_repository.dart';
import '../domain/case_fee.dart';
import '../domain/lawyer_case_draft.dart';
import 'case_actions.dart' show caseTypeLabel, feeStatusLabel;
import 'voice_note_row.dart';
import '../../lawyer_profile/data/lawyer_work_repository.dart';
import '../../lawyer_profile/presentation/lawyer_work_screen.dart'
    show lawyerWorkProvider;
import '../../../l10n/generated/app_localizations.dart';

String _errorText(CaseFieldError error, CaseField field, bool ur) {
  return switch (error) {
    CaseFieldError.required => switch (field) {
      CaseField.title => ur ? 'مقدمے کا عنوان لکھیں۔' : 'Enter the case title.',
      CaseField.clientName =>
        ur ? 'موکل کا نام لکھیں۔' : 'Enter the client name.',
      CaseField.caseType => ur ? 'مقدمے کی قسم چنیں۔' : 'Choose a case type.',
      CaseField.court =>
        ur ? 'عدالت یا مقام لکھیں۔' : 'Enter the court or place.',
      CaseField.hearingDate =>
        ur ? 'اگلی سماعت کی تاریخ چنیں۔' : 'Choose the next hearing date.',
      CaseField.hearingTime =>
        ur ? 'سماعت کا وقت چنیں۔' : 'Choose the hearing time.',
      CaseField.fee => ur ? 'فیس لکھیں۔' : 'Enter the fee.',
      CaseField.notes => ur ? 'نوٹس لکھیں۔' : 'Enter notes.',
    },
    CaseFieldError.tooLong => switch (field) {
      CaseField.title =>
        ur
            ? 'عنوان $caseTitleMaxLength حروف سے کم رکھیں۔'
            : 'Keep the title under $caseTitleMaxLength characters.',
      CaseField.court =>
        ur
            ? 'عدالت $caseCourtMaxLength حروف سے کم رکھیں۔'
            : 'Keep the court under $caseCourtMaxLength characters.',
      CaseField.clientName =>
        ur
            ? 'نام $caseClientNameMaxLength حروف سے کم رکھیں۔'
            : 'Keep the name under $caseClientNameMaxLength characters.',
      _ =>
        ur
            ? 'نوٹس $caseNotesMaxLength حروف سے کم رکھیں۔'
            : 'Keep notes under $caseNotesMaxLength characters.',
    },
    CaseFieldError.pastDate =>
      ur
          ? 'آج کے بعد کی تاریخ اور وقت چنیں۔'
          : 'Choose a date and time that has not passed.',
    CaseFieldError.invalidFee =>
      ur ? 'فیس صرف ہندسوں میں لکھیں۔' : 'Enter the fee as whole rupees.',
    CaseFieldError.feeMustBePositive =>
      ur
          ? 'صفر سے زیادہ فیس لکھیں، یا مفت چنیں۔'
          : 'Enter a fee above zero, or choose Free.',
  };
}

/// S19 New Case (lawyer). Saves a case through create_case. One that comes
/// from an accepted request can be shared with its citizen, and only here:
/// the server offers no way to share a case later.
class NewCaseScreen extends ConsumerStatefulWidget {
  const NewCaseScreen({super.key, this.requestId, this.now = DateTime.now});

  /// The accepted request the case comes from.
  final String? requestId;

  /// The current time, on which the pickers open. Tests give a fixed one.
  final DateTime Function() now;

  @override
  ConsumerState<NewCaseScreen> createState() => _NewCaseScreenState();
}

class _NewCaseScreenState extends ConsumerState<NewCaseScreen> {
  final _title = TextEditingController();
  final _clientName = TextEditingController();
  final _court = TextEditingController();
  final _fee = TextEditingController();
  final _notes = TextEditingController();
  CaseType? _type;
  DateTime? _hearingDate;
  TimeOfDay? _hearingTime;
  int? _reminderMinutes;
  CasePayment _payment = CasePayment.unpaid;
  VoiceRecording? _voice;

  /// The accepted request whose citizen follows the case. Null for a case that
  /// only the lawyer sees.
  String? _notify;
  bool _voiceNeedsClient = false;
  Map<CaseField, CaseFieldError> _errors = const {};
  bool _busy = false;
  String? _saveMessage;

  /// Set once a save went out without an answer. The case may exist then, so
  /// the next save looks for it before creating it again.
  bool _saveUnconfirmed = false;

  /// The name filled in from the request. Alone it is nothing the lawyer
  /// would lose.
  String? _filledName;

  /// The accepted requests whose citizen is still there.
  List<LawyerWorkItem> _acceptedRequests() {
    final owner = ref.watch(lawyerOwnerProvider);
    if (owner == null) return const [];
    final requests = ref
        .watch(lawyerWorkProvider((owner: owner, cases: false)))
        .value;
    return [
      for (final request in requests ?? const <LawyerWorkItem>[])
        if (request.status == 'accepted' && !request.contact.isGone) request,
    ];
  }

  void _fillClientName(List<LawyerWorkItem> requests) {
    if (widget.requestId == null || _filledName != null) return;
    for (final request in requests) {
      final name = request.citizenName;
      if (request.id != widget.requestId || name == null) continue;
      _filledName = name;
      // A field cannot change while the page is being built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _clientName.text.isEmpty) _clientName.text = name;
      });
    }
  }

  void _setNotify(String? requestId, List<LawyerWorkItem> requests) {
    setState(() {
      _notify = requestId;
      _voiceNeedsClient = false;
    });
    final name = requests
        .where((request) => request.id == requestId)
        .firstOrNull
        ?.citizenName;
    if (name != null && _clientName.text.trim().isEmpty) {
      _clientName.text = name;
      _clearError(CaseField.clientName);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _clientName.dispose();
    _court.dispose();
    _fee.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime? get _hearingAt {
    final date = _hearingDate;
    final time = _hearingTime;
    if (date == null || time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _clearError(CaseField field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors = Map.of(_errors)..remove(field));
    }
  }

  /// Takes focus off the text fields before a picker opens. When a picker
  /// closes, Flutter gives focus back to the last focused field, which
  /// reopened the keyboard over the date and time rows.
  void _dropTextFocus() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _pickDate() async {
    _dropTextFocus();
    final now = widget.now();
    final picked = await showDatePicker(
      context: context,
      currentDate: now,
      initialDate: _hearingDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      builder: AppTheme.picker,
    );
    if (picked != null && mounted) {
      setState(() {
        _hearingDate = picked;
        _errors = Map.of(_errors)..remove(CaseField.hearingDate);
      });
    }
  }

  Future<void> _pickTime() async {
    _dropTextFocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: _hearingTime ?? TimeOfDay.fromDateTime(widget.now()),
      builder: AppTheme.picker,
    );
    if (picked != null && mounted) {
      setState(() {
        _hearingTime = picked;
        _errors = Map.of(_errors)..remove(CaseField.hearingTime);
      });
    }
  }

  /// Whether anything has been typed or chosen, so leaving would lose it.
  bool get _hasEntries =>
      [_title, _clientName, _court, _fee, _notes].any(
        (field) =>
            field.text.trim().isNotEmpty &&
            !(field == _clientName && field.text == _filledName),
      ) ||
      _type != null ||
      _hearingDate != null ||
      _hearingTime != null ||
      _reminderMinutes != null ||
      _payment != CasePayment.unpaid ||
      _voice != null ||
      _notify != null;

  /// Back to Cases after a save. Cases opened this screen and is told that a
  /// case was saved. With nothing under this screen, Cases is opened instead.
  void _returnToCases() {
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(lawyerCasesPath);
    }
  }

  /// Asks once more before a case is shared.
  Future<bool> _confirmSharing(bool ur, String client) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(
          ur
              ? 'یہ مقدمہ ${isolated(client)} کے ساتھ شیئر کریں؟'
              : 'Share this case with ${isolated(client)}?',
        ),
        content: Text(
          ur
              ? 'یہ مقدمہ اس شہری کو ملے گا جس کی درخواست آپ نے قبول کی۔ وہ عنوان، تاریخ، عدالت، مرحلہ اور وہ اپڈیٹس دیکھے گا جو آپ دکھانا چاہیں۔ نجی نوٹس اور فیس آپ کے پاس رہتے ہیں۔'
              : 'It goes to the citizen whose request you accepted. They will see the title, date, court, stage and the updates you choose to show. Private notes and the fee stay with you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(ur ? 'منسوخ' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(ur ? 'محفوظ اور شیئر کریں' : 'Save and share'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _save() async {
    final ur = isUrduContext(context);
    final errors = validateNewCase(
      title: _title.text,
      clientName: _clientName.text,
      caseType: _type,
      court: _court.text,
      hearingDate: _hearingDate,
      hasHearingTime: _hearingTime != null,
      hearingAt: _hearingAt,
      payment: _payment,
      feeText: _fee.text,
      notes: _notes.text,
      now: widget.now(),
    );
    setState(() {
      _errors = errors;
      _saveMessage = null;
      _voiceNeedsClient = _voice != null && _notify == null;
    });
    if (errors.isNotEmpty || _voiceNeedsClient) return;

    final auth = ref.read(authenticationControllerProvider);
    if (auth is! AuthenticationAuthenticated) return;
    final draft = NewCaseDraft(
      title: _title.text.trim(),
      clientName: _clientName.text.trim(),
      caseType: _type!,
      court: _court.text.trim(),
      hearingAt: _hearingAt!,
      reminderMinutes: _reminderMinutes,
      feePaisa: _payment == CasePayment.free
          ? 0
          : parseFeeRupees(_fee.text)! * 100,
      payment: _payment,
      notes: _notes.text.trim(),
      requestId: _notify ?? widget.requestId,
      share: _notify != null,
    );
    if (draft.share && !await _confirmSharing(ur, draft.clientName)) return;
    if (!mounted) return;
    setState(() => _busy = true);
    if (draft.reminderMinutes != null) {
      // Whatever the answer, the case is saved. Its card says when the phone
      // does not show reminders.
      try {
        await ref.read(hearingRemindersProvider).ask();
      } catch (_) {}
      if (!mounted) return;
    }
    final repository = ref.read(lawyerCaseRepositoryProvider);
    final lawyerId = auth.identity.userId;
    try {
      // After an unconfirmed save the case may already exist; it is looked
      // for first, so saving again never creates it twice.
      final saved = _saveUnconfirmed
          ? await repository.findSaved(lawyerId, draft)
          : null;
      final caseId = saved ?? await repository.create(lawyerId, draft);
      if (!mounted) return;
      await _addToCase(lawyerId, caseId);
      if (!mounted) return;
      _returnToCases();
    } catch (error) {
      if (!mounted) return;
      final problem = error is CaseSaveFailure
          ? error.problem
          : CaseSaveProblem.unconfirmed;
      setState(() {
        _busy = false;
        if (problem == CaseSaveProblem.unconfirmed) _saveUnconfirmed = true;
        _saveMessage = switch (problem) {
          CaseSaveProblem.blocked => AppLocalizations.of(
            context,
          ).refusedBlocked,
          CaseSaveProblem.notSaved =>
            ur
                ? 'مقدمہ محفوظ نہیں ہوا۔ آپ کی معلومات اسی اسکرین پر موجود ہیں۔ دوبارہ کوشش کریں۔'
                : 'The case was not saved. Your entries are kept. Try again.',
          CaseSaveProblem.unconfirmed =>
            ur
                ? 'ایپ تصدیق نہیں کر سکی کہ مقدمہ محفوظ ہوا۔ آپ کی معلومات اسی اسکرین پر موجود ہیں۔ کنکشن چیک کر کے دوبارہ محفوظ کریں؛ مقدمہ دو بار محفوظ نہیں ہوگا۔'
                : 'The app could not confirm that the case was saved. Your entries are kept. Check your connection and save again; the case will not be saved twice.',
        };
      });
    }
  }

  /// The payment and the voice note go on the case once it is there. The case
  /// is saved whatever becomes of them, so they are said on Cases.
  Future<void> _addToCase(String lawyerId, String caseId) async {
    final text = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    void say(String words) =>
        messenger.showSnackBar(SnackBar(content: Text(words)));
    if (_payment == CasePayment.paid) {
      try {
        await ref
            .read(caseProgressRepositoryProvider)
            .markPaid(lawyerId, caseId);
      } catch (_) {
        say(text.casePaidNotSaved);
      }
    }
    if (_voice case final voice? when mounted) {
      try {
        await ref
            .read(voiceNoteRepositoryProvider)
            .save(lawyerId, caseId, voice);
      } catch (_) {
        say(text.voiceNoteNotSaved);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final requests = _acceptedRequests();
    _fillClientName(requests);
    final ur = isUrduContext(context);
    final text = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    String? err(CaseField field) =>
        _errors[field] == null ? null : _errorText(_errors[field]!, field, ur);

    Widget field(
      CaseField which,
      String label,
      TextEditingController controller, {
      bool digits = false,
      int lines = 1,
    }) => LabeledField(
      label: label,
      child: TextField(
        enableIMEPersonalizedLearning: false,
        controller: controller,
        keyboardType: digits ? TextInputType.number : null,
        inputFormatters: [if (digits) FilteringTextInputFormatter.digitsOnly],
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 3,
        decoration: InputDecoration(errorText: err(which), errorMaxLines: 3),
        onChanged: (_) => _clearError(which),
      ),
    );

    // Whoever could be notified: the citizen of the request the form was opened
    // from is there even while the requests are not loaded.
    final people = {
      for (final request in requests)
        request.id: text.caseNotifyPerson(
          isolated(request.citizenName ?? text.requestCitizen),
        ),
    };
    if (widget.requestId case final id?) {
      people.putIfAbsent(id, () => text.caseNotifyClient);
    }
    final typeError = err(CaseField.caseType);
    final client = _clientName.text.trim();

    return UnsavedEntries(
      hasEntries: () => _hasEntries,
      busy: _busy,
      question: ur ? 'یہ مقدمہ ترک کریں؟' : 'Discard this case?',
      child: EntryPage(
        title: ur ? 'نیا مقدمہ' : 'New Case',
        gap: 10,
        chip: HaqChip(ur ? 'وکیل' : 'Lawyer'),
        bottomNavigationBar: LawyerNavigation(selectedIndex: 1, ur: ur),
        children: [
          field(CaseField.title, text.caseTitle, _title),
          field(CaseField.clientName, text.caseClientName, _clientName),
          field(CaseField.court, text.caseCourt, _court),
          LabeledField(
            label: text.caseType,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    for (final type in CaseType.values)
                      HaqChoice(
                        label: caseTypeLabel(type, ur),
                        soft: true,
                        selected: _type == type,
                        onSelected: (_) => setState(() {
                          _type = type;
                          _errors = Map.of(_errors)..remove(CaseField.caseType);
                        }),
                      ),
                  ],
                ),
                if (typeError != null)
                  Text(
                    typeError,
                    style: Theme.of(context).textTheme.bodySmall!
                        .copyWith(color: Theme.of(context).colorScheme.error),
                  ),
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                child: _PickerField(
                  label: text.caseDate,
                  value: switch (_hearingDate) {
                    final date? => DateFormat(
                      'd MMM yyyy',
                      locale,
                    ).format(date),
                    null => null,
                  },
                  hint: text.caseDateChoose,
                  error: err(CaseField.hearingDate),
                  onTap: _pickDate,
                ),
              ),
              Expanded(
                child: _PickerField(
                  label: text.caseTime,
                  // In one piece: in Urdu, "PM" would stand in front of the
                  // numbers.
                  value: switch (_hearingTime) {
                    final time? => isolated(time.format(context)),
                    null => null,
                  },
                  hint: text.caseTimeChoose,
                  error: err(CaseField.hearingTime),
                  onTap: _pickTime,
                ),
              ),
            ],
          ),
          LabeledField(
            label: text.caseRemind,
            child: DropdownButtonFormField<int?>(
              initialValue: _reminderMinutes,
              style: Theme.of(context).textTheme.bodyMedium,
              items: [
                DropdownMenuItem(child: Text(text.caseRemindNone)),
                DropdownMenuItem(
                  value: caseReminderOneDayBefore,
                  child: Text(text.caseRemindDay),
                ),
              ],
              onChanged: (value) => setState(() => _reminderMinutes = value),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              if (_payment != CasePayment.free)
                Expanded(
                  child: field(CaseField.fee, text.caseFee, _fee, digits: true),
                ),
              Expanded(
                child: LabeledField(
                  label: text.casePayment,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final (payment, label) in [
                        (
                          CasePayment.unpaid,
                          feeStatusLabel(FeeStatus.unpaid, ur),
                        ),
                        (CasePayment.paid, feeStatusLabel(FeeStatus.paid, ur)),
                        (CasePayment.free, feeStatusLabel(FeeStatus.free, ur)),
                      ])
                        HaqChoice(
                          label: label,
                          soft: true,
                          selected: _payment == payment,
                          onSelected: (_) => setState(() {
                            _payment = payment;
                            _errors = Map.of(_errors)..remove(CaseField.fee);
                          }),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          field(CaseField.notes, text.casePrivateNotes, _notes, lines: 2),
          if (people.isNotEmpty) ...[
            VoiceRecorderRow(
              recording: _voice,
              enabled: !_busy,
              onPage: true,
              onChanged: (recording) => setState(() {
                _voice = recording;
                _voiceNeedsClient = false;
              }),
            ),
            LabeledField(
              label: text.caseNotify,
              child: DropdownButtonFormField<String?>(
                initialValue: _notify,
                isExpanded: true,
                style: Theme.of(context).textTheme.bodyMedium,
                decoration: InputDecoration(
                  errorText: _voiceNeedsClient ? text.caseNotifyVoice : null,
                  errorMaxLines: 3,
                ),
                items: [
                  DropdownMenuItem(child: Text(text.caseNotifyNobody)),
                  for (final MapEntry(key: id, value: name) in people.entries)
                    DropdownMenuItem(
                      value: id,
                      child: Text(name, softWrap: false),
                    ),
                ],
                onChanged: _busy ? null : (id) => _setNotify(id, requests),
              ),
            ),
          ],
          HaqNote(
            people.isEmpty
                ? text.caseNotifyNoRequest
                : _notify == null
                ? text.caseOnlyYou
                : text.caseClientSees(
                    client.isEmpty ? text.requestCitizen : isolated(client),
                  ),
          ),
          if (_saveMessage case final message?)
            HaqActionNotice(message: message)
          else if (_errors.isNotEmpty)
            HaqActionNotice(
              message: ur
                  ? 'نشان زدہ خانے درست کریں، پھر محفوظ کریں۔'
                  : 'Correct the highlighted fields, then save again.',
            ),
          if (_busy) const LinearProgressIndicator(),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(text.caseSave),
          ),
        ],
      ),
    );
  }
}

/// A box that opens a picker, with what was chosen in it.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.hint,
    required this.error,
    required this.onTap,
  });
  final String label;
  final String? value;
  final String hint;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!;
    return LabeledField(
      label: label,
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: InputDecorator(
              decoration: InputDecoration(errorText: error, errorMaxLines: 3),
              child: Text(
                value ?? hint,
                style: value == null
                    ? style.copyWith(color: HaqPalette.of(context).mute)
                    : style,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
