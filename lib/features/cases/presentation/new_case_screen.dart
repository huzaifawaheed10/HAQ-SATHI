import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/signed_in_user.dart';
import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/lawyer_navigation.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../auth/presentation/authentication_state.dart';
import '../data/lawyer_case_repository.dart';
import '../data/phone_hearing_reminders.dart';
import '../domain/lawyer_case_draft.dart';
import 'case_actions.dart' show caseTypeLabel;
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
          ? 'غیر ادا شدہ مقدمے کی فیس صفر سے زیادہ ہونی چاہیے۔'
          : 'An unpaid case needs a fee above zero.',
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
  bool _share = false;
  Map<CaseField, CaseFieldError> _errors = const {};
  bool _busy = false;
  String? _saveMessage;

  /// Set once a save went out without an answer. The case may exist then, so
  /// the next save looks for it before creating it again.
  bool _saveUnconfirmed = false;

  /// The name filled in from the request. Alone it is nothing the lawyer
  /// would lose.
  String? _filledName;

  void _fillClientName() {
    final requestId = widget.requestId;
    if (requestId == null || _filledName != null) return;
    final owner = ref.watch(lawyerOwnerProvider);
    if (owner == null) return;
    final requests = ref
        .watch(lawyerWorkProvider((owner: owner, cases: false)))
        .value;
    for (final request in requests ?? const <LawyerWorkItem>[]) {
      final name = request.citizenName;
      if (request.id != requestId || name == null) continue;
      _filledName = name;
      // A field cannot change while the page is being built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _clientName.text.isEmpty) _clientName.text = name;
      });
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
      _share;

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
    });
    if (errors.isNotEmpty) return;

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
      requestId: widget.requestId,
      share: _share,
    );
    if (_share && !await _confirmSharing(ur, draft.clientName)) return;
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
      final alreadySaved =
          _saveUnconfirmed && await repository.isSaved(lawyerId, draft);
      if (!alreadySaved) await repository.create(lawyerId, draft);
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

  @override
  Widget build(BuildContext context) {
    _fillClientName();
    final ur = isUrduContext(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final dateText = _hearingDate == null
        ? (ur ? 'تاریخ چنیں' : 'Choose a date')
        : DateFormat.yMMMd(locale).format(_hearingDate!);
    final timeText = _hearingTime == null
        ? (ur ? 'وقت چنیں' : 'Choose a time')
        // In one piece: in Urdu, "PM" would stand in front of the numbers.
        : isolated(_hearingTime!.format(context));

    String? err(CaseField field) =>
        _errors[field] == null ? null : _errorText(_errors[field]!, field, ur);

    final title = ur ? 'نیا مقدمہ' : 'New Case';
    return UnsavedEntries(
      hasEntries: () => _hasEntries,
      busy: _busy,
      question: ur ? 'یہ مقدمہ ترک کریں؟' : 'Discard this case?',
      child: EntryPage(
        title: title,
        compactHeader: true,
        brandedAppBar: true,
        showBackButton: false,
        header: EntryScreenHeader.neutral(
          title: title,
          pill: ur ? 'وکیل' : 'Lawyer',
        ),
        bottomNavigationBar: LawyerNavigation(selectedIndex: 1, ur: ur),
        children: [
          TextField(
            enableIMEPersonalizedLearning: false,
            controller: _title,
            maxLength: caseTitleMaxLength,
            decoration: InputDecoration(
              labelText: ur ? 'مقدمے کا عنوان' : 'Case title',
              errorText: err(CaseField.title),
            ),
            onChanged: (_) => _clearError(CaseField.title),
          ),
          const SizedBox(height: 12),
          TextField(
            enableIMEPersonalizedLearning: false,
            controller: _clientName,
            maxLength: caseClientNameMaxLength,
            decoration: InputDecoration(
              labelText: ur ? 'موکل کا نام' : 'Client name',
              errorText: err(CaseField.clientName),
            ),
            onChanged: (_) => _clearError(CaseField.clientName),
          ),
          const SizedBox(height: 12),
          TextField(
            enableIMEPersonalizedLearning: false,
            controller: _court,
            maxLength: caseCourtMaxLength,
            decoration: InputDecoration(
              labelText: ur ? 'عدالت / مقام' : 'Court / place',
              errorText: err(CaseField.court),
            ),
            onChanged: (_) => _clearError(CaseField.court),
          ),
          const SizedBox(height: 12),
          Text(
            ur ? 'مقدمے کی قسم' : 'Case type',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in CaseType.values)
                ChoiceChip(
                  label: Text(caseTypeLabel(type, ur)),
                  selected: _type == type,
                  onSelected: (_) => setState(() {
                    _type = type;
                    _errors = Map.of(_errors)..remove(CaseField.caseType);
                  }),
                ),
            ],
          ),
          if (err(CaseField.caseType) != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                err(CaseField.caseType)!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          const SizedBox(height: 12),
          InputDecorator(
            decoration: InputDecoration(
              labelText: ur ? 'اگلی سماعت کی تاریخ' : 'Next hearing date',
              errorText: err(CaseField.hearingDate),
            ),
            child: Row(
              children: [
                Expanded(child: Text(dateText)),
                TextButton(
                  onPressed: _pickDate,
                  child: Text(ur ? 'تاریخ منتخب کریں' : 'Pick date'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          InputDecorator(
            decoration: InputDecoration(
              labelText: ur ? 'سماعت کا وقت' : 'Hearing time',
              errorText: err(CaseField.hearingTime),
            ),
            child: Row(
              children: [
                Expanded(child: Text(timeText)),
                TextButton(
                  onPressed: _pickTime,
                  child: Text(ur ? 'وقت منتخب کریں' : 'Pick time'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            initialValue: _reminderMinutes,
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              labelText: ur ? 'یاد دہانی' : 'Remind me',
            ),
            items: [
              DropdownMenuItem<int?>(
                value: null,
                child: Text(ur ? 'کوئی نہیں' : 'None'),
              ),
              DropdownMenuItem<int?>(
                value: caseReminderOneDayBefore,
                child: Text(ur ? 'ایک دن پہلے' : '1 day before'),
              ),
            ],
            onChanged: (value) => setState(() => _reminderMinutes = value),
          ),
          const SizedBox(height: 12),
          Text(ur ? 'ادائیگی' : 'Payment', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          SegmentedButton<CasePayment>(
            segments: [
              ButtonSegment(
                value: CasePayment.unpaid,
                label: Text(ur ? 'غیر ادا شدہ' : 'Unpaid'),
              ),
              ButtonSegment(
                value: CasePayment.free,
                label: Text(ur ? 'مفت' : 'Free'),
              ),
            ],
            selected: {_payment},
            onSelectionChanged: (selection) => setState(() {
              _payment = selection.first;
              _errors = Map.of(_errors)..remove(CaseField.fee);
            }),
          ),
          if (_payment == CasePayment.unpaid) ...[
            const SizedBox(height: 12),
            TextField(
              enableIMEPersonalizedLearning: false,
              controller: _fee,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: ur ? 'فیس (روپے)' : 'Fee (Rs.)',
                errorText: err(CaseField.fee),
              ),
              onChanged: (_) => _clearError(CaseField.fee),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            enableIMEPersonalizedLearning: false,
            controller: _notes,
            minLines: 3,
            maxLines: 6,
            maxLength: caseNotesMaxLength,
            decoration: InputDecoration(
              label: FieldLabel(
                ur
                    ? 'نجی نوٹس (صرف آپ دیکھ سکتے ہیں)'
                    : 'Private notes (only you can see)',
              ),
              errorText: err(CaseField.notes),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(ur ? 'موکل کو اطلاع دیں' : 'Notify client'),
            value: _share,
            onChanged: widget.requestId == null || _busy
                ? null
                : (value) => setState(() => _share = value),
          ),
          Text(
            widget.requestId == null
                ? (ur
                      ? 'صرف وہ مقدمہ شیئر ہو سکتا ہے جو قبول شدہ درخواست سے بنایا جائے۔'
                      : 'Only a case made from an accepted request can be shared.')
                : (ur
                      ? 'صرف مطلع کیا گیا موکل عنوان، تاریخ، عدالت، مرحلہ اور شیئر شدہ اپڈیٹس دیکھ سکے گا۔ نجی نوٹس اور فیس آپ کے پاس رہتے ہیں۔ یہ انتخاب صرف ابھی ہو سکتا ہے، بعد میں نہیں۔'
                      : 'Only the notified client will see the title, date, court, stage and shared updates. Private notes and fees stay with you. You can only choose this now, not later.'),
            style: theme.textTheme.bodySmall,
          ),
          if (_saveMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _saveMessage!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(ur ? 'مقدمہ محفوظ کریں' : 'Save Case'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : () => LeaveScope.back(context),
            child: Text(ur ? 'منسوخ' : 'Cancel'),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_errors.isNotEmpty && _saveMessage == null)
            HaqEmptyState(
              icon: Icons.edit_note,
              title: ur ? 'فارم میں غلطیاں ہیں' : 'Fix the highlighted fields',
              body: ur
                  ? 'نشان زدہ خانے درست کریں، پھر محفوظ کریں۔'
                  : 'Correct the highlighted fields, then save again.',
            ),
        ],
      ),
    );
  }
}
