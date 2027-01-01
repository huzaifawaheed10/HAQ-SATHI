import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n_context.dart';
import '../../../core/platform/reminder_service.dart';
import '../../../core/widgets/haq_widgets.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../../requests/domain/consultation.dart';
import '../../requests/presentation/request_providers.dart';
import '../domain/legal_case.dart';
import 'case_providers.dart';

/// Creates a case, or edits one when [caseId] is given.
class CaseFormScreen extends ConsumerStatefulWidget {
  const CaseFormScreen({this.caseId, this.requestId, super.key});

  final String? caseId;
  final String? requestId;

  @override
  ConsumerState<CaseFormScreen> createState() => _CaseFormScreenState();
}

class _CaseFormScreenState extends ConsumerState<CaseFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _client = TextEditingController();
  final _court = TextEditingController();
  final _type = TextEditingController();
  final _fee = TextEditingController();
  final _notes = TextEditingController();
  LegalCase? _editing;
  DateTime? _hearing;
  int? _reminder = 1440;
  bool _free = false;
  bool _share = false;
  String? _requestId;

  @override
  void initState() {
    super.initState();
    _requestId = widget.requestId;
    _editing = ref
        .read(myCasesProvider)
        .value
        ?.where((item) => item.id == widget.caseId)
        .firstOrNull;
    if (_editing case final item?) {
      _title.text = item.title;
      _client.text = item.clientName;
      _court.text = item.court;
      _type.text = item.caseType;
      _fee.text = formatRupees(item.feePaisa);
      _notes.text = item.privateNotes ?? '';
      _hearing = item.hearingAt?.toLocal();
      _reminder = item.reminderMinutes;
      _free = item.payment == PaymentStatus.free;
    } else {
      _client.text =
          ref
              .read(consultationsProvider)
              .value
              ?.where((item) => item.id == _requestId)
              .firstOrNull
              ?.counterpartName ??
          '';
    }
  }

  @override
  void dispose() {
    for (final controller in [_title, _client, _court, _type, _fee, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickHearing() async {
    final now = DateTime.now();
    final start = _hearing ?? now.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _hearing ?? DateTime(date.year, date.month, date.day, 10),
      ),
    );
    if (time == null || !mounted) return;
    setState(
      () => _hearing = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l = context.l10n;
    final reminder = _hearing == null ? null : _reminder;
    final draft = CaseDraft(
      title: _title.text.trim(),
      clientName: _client.text.trim(),
      court: _court.text.trim(),
      caseType: _type.text.trim(),
      feePaisa: _free ? 0 : parseRupees(_fee.text)!,
      hearingAt: _hearing,
      reminderMinutes: reminder,
      privateNotes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );
    final repository = ref.read(caseRepositoryProvider);
    if (_editing case final item?) {
      await repository.update(item.id, draft);
    } else {
      await repository.create(
        draft,
        free: _free,
        share: _share && _requestId != null,
        requestId: _requestId,
      );
    }
    final allowed =
        reminder == null ||
        await ref.read(reminderServiceProvider).requestPermission();
    ref.invalidate(myCasesProvider);
    if (!mounted) return;
    showMessage(context, allowed ? l.saved : l.savedNoReminder);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final item = _editing;
    if (widget.caseId != null && item == null) {
      return HaqScaffold(
        title: l.editCase,
        children: [
          MessageState(icon: LucideIcons.folderX, title: l.caseMissing),
        ],
      );
    }
    final accepted = [
      for (final request
          in ref.watch(consultationsProvider).value ?? const <Consultation>[])
        if (request.iAmLawyer && request.status == ConsultationStatus.accepted)
          request,
    ];
    final types = {
      for (final area in ref.watch(practiceAreasProvider).value ?? const [])
        area.nameEn as String: area.name(urdu: context.isUrdu) as String,
      'Civil': l.civil,
    };
    String? required(String value) => value.isEmpty ? l.required : null;
    return HaqScaffold(
      title: item == null ? l.newCaseTitle : l.editCase,
      bottom: ActionButton(l.saveCase, onPressed: _save),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              if (item == null && accepted.isNotEmpty) ...[
                FieldLabel(l.linkClient),
                DropdownButtonFormField<String?>(
                  initialValue:
                      accepted.any((request) => request.id == _requestId)
                      ? _requestId
                      : null,
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(child: Text(l.noLinkedClient)),
                    for (final request in accepted)
                      DropdownMenuItem(
                        value: request.id,
                        child: Text(
                          '${request.counterpartName} · '
                          '${context.date(request.createdAt)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _requestId = value;
                    if (value == null) _share = false;
                    if (_client.text.isEmpty && value != null) {
                      _client.text = accepted
                          .firstWhere((request) => request.id == value)
                          .counterpartName;
                    }
                  }),
                ),
                SwitchRow(
                  label: l.shareCase,
                  subtitle: l.shareCaseBody,
                  value: _share && _requestId != null,
                  onChanged: _requestId == null
                      ? null
                      : (value) => setState(() => _share = value),
                ),
              ],
              LabeledField(
                label: l.caseTitleField,
                controller: _title,
                maxLength: 200,
                validator: required,
              ),
              LabeledField(
                label: l.clientName,
                controller: _client,
                maxLength: 160,
                validator: required,
              ),
              LabeledField(
                label: l.courtPlace,
                controller: _court,
                maxLength: 160,
                validator: required,
              ),
              LabeledField(
                label: l.caseType,
                controller: _type,
                maxLength: 120,
                validator: required,
              ),
              ChoiceChips(
                options: types,
                selected: {_type.text},
                onSelected: (value) => setState(() => _type.text = value),
              ),
              FieldLabel(l.hearingDateTime),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickHearing,
                      icon: const Icon(LucideIcons.calendarDays),
                      label: Text(
                        _hearing == null
                            ? l.chooseDate
                            : context.dateTime(_hearing!),
                      ),
                    ),
                  ),
                  if (_hearing != null)
                    IconButton(
                      tooltip: l.clear,
                      onPressed: () => setState(() => _hearing = null),
                      icon: const Icon(LucideIcons.x),
                    ),
                ],
              ),
              if (_hearing != null) ...[
                FieldLabel(l.remindMe),
                ChoiceChips<int?>(
                  options: {
                    null: l.noReminder,
                    60: l.remindHour,
                    120: l.remind2Hours,
                    1440: l.remindDay,
                    2880: l.remind2Days,
                  },
                  selected: {_reminder},
                  onSelected: (value) => setState(() => _reminder = value),
                ),
              ],
              if (item == null)
                SwitchRow(
                  label: l.freeCase,
                  value: _free,
                  onChanged: (value) => setState(() => _free = value),
                ),
              if (!_free)
                LabeledField(
                  label: l.feeRupees,
                  controller: _fee,
                  ltr: true,
                  // The server locks the amount once it is marked paid.
                  enabled: item?.payment != PaymentStatus.paid,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) =>
                      (parseRupees(value) ?? 0) > 0 ? null : l.invalidFee,
                ),
              LabeledField(
                label: l.privateNotesOnly,
                controller: _notes,
                maxLines: 6,
                maxLength: 12000,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
