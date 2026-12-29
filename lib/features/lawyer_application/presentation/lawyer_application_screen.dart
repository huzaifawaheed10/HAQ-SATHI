import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/city_field.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/platform/photo_picker.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../../lawyer_profile/domain/lawyer_profile.dart';
import '../domain/lawyer_application.dart';
import 'lawyer_application_controller.dart';
import 'lawyer_application_status_screen.dart';

class LawyerApplicationScreen extends ConsumerStatefulWidget {
  const LawyerApplicationScreen({super.key});

  @override
  ConsumerState<LawyerApplicationScreen> createState() =>
      _LawyerApplicationScreenState();
}

class _LawyerApplicationScreenState
    extends ConsumerState<LawyerApplicationScreen> {
  /// What was last sent. The form makes room for the check of a submission
  /// without an answer, and starts with these when nothing had arrived.
  ApplicationEntries? _sent;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(lawyerApplicationControllerProvider);
    return EntryPage(
      showBackButton: true,
      title: text.lawyerApplicationTitle,
      children: [
        if (state is ApplicationLoading) ...[
          const LinearProgressIndicator(),
          Text(text.applicationLoading),
        ] else if (state is ApplicationError) ...[
          EntryCard(
            child: Text(
              state.uncertain
                  ? text.applicationUncertain
                  : text.applicationFailed,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: ref
                .read(lawyerApplicationControllerProvider.notifier)
                .reload,
            child: Text(text.retry),
          ),
        ] else if (state is ApplicationReady) ...[
          Text(
            state.application?.status == ApplicationStatus.pending
                ? text.serverCitizen
                : text.applicationIntro,
          ),
          const SizedBox(height: 16),
          // The same status card as the status screen, so the date the
          // server recorded shows as soon as an application is pending.
          if (state.application?.status == ApplicationStatus.pending)
            ApplicationStatusCard(application: state.application)
          else
            _ApplicationForm(
              ready: state,
              entries: _sent,
              onSend: (entries) => _sent = entries,
            ),
        ],
        const SizedBox(height: 16),
        TextButton(
          onPressed: state is ApplicationReady && state.submitting
              ? null
              : () => LeaveScope.back(context),
          child: Text(MaterialLocalizations.of(context).backButtonTooltip),
        ),
        TextButton(
          onPressed: () async {
            if (await LeaveScope.confirm(context, signingOut: true)) {
              await ref
                  .read(authenticationControllerProvider.notifier)
                  .signOut();
            }
          },
          child: Text(text.signOut),
        ),
      ],
    );
  }
}

class _ApplicationForm extends ConsumerStatefulWidget {
  const _ApplicationForm({
    required this.ready,
    required this.entries,
    required this.onSend,
  });
  final ApplicationReady ready;
  final ApplicationEntries? entries;
  final ValueChanged<ApplicationEntries> onSend;
  @override
  ConsumerState<_ApplicationForm> createState() => _ApplicationFormState();
}

class _ApplicationFormState extends ConsumerState<_ApplicationForm> {
  final form = GlobalKey<FormState>();
  bool hasValidated = false;

  LawyerApplication? get _before => widget.ready.application;
  Applicant? get _applicant => widget.ready.applicant;

  late final fullName = TextEditingController(
    text: widget.entries?.fullName ?? _applicant?.name,
  );
  late final license = TextEditingController(
    text: widget.entries?.license ?? _before?.license,
  );
  late final council = TextEditingController(
    text: widget.entries?.barCouncil ?? _before?.barCouncil,
  );
  late final city = TextEditingController(
    text: widget.entries?.city ?? _applicant?.city,
  );
  late final education = TextEditingController(
    text: widget.entries?.education ?? _before?.education,
  );
  late int? area = _offered(
    widget.entries?.practiceAreaId ?? _before?.practiceAreaId,
  );
  late Uint8List? photo = widget.entries?.photo;

  /// The photo of the last application, until it is removed or replaced.
  late String? photoBefore = widget.entries == null
      ? _before?.barCardPath
      : widget.entries!.barCardPath;
  bool photoUnreadable = false;

  List<LawyerPracticeArea> get _areas => _applicant?.areas ?? const [];

  /// [id], unless this area is no longer offered. Then one has to be chosen
  /// again.
  int? _offered(int? id) => _areas.any((area) => area.id == id) ? id : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Field validators receive new localized messages after their widgets
    // rebuild. Revalidate visible errors once that rebuild has completed.
    Localizations.localeOf(context);
    if (hasValidated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) form.currentState?.validate();
      });
    }
  }

  @override
  void dispose() {
    for (final field in [fullName, license, council, city, education]) {
      field.dispose();
    }
    super.dispose();
  }

  bool get _changed {
    bool differs(TextEditingController field, String? saved) =>
        field.text.trim() != (saved ?? '').trim();
    return differs(fullName, _applicant?.name) ||
        differs(license, _before?.license) ||
        differs(council, _before?.barCouncil) ||
        differs(city, _applicant?.city) ||
        differs(education, _before?.education) ||
        area != _offered(_before?.practiceAreaId) ||
        photo != null ||
        photoBefore != _before?.barCardPath;
  }

  Future<void> _choosePhoto() async {
    Uint8List? chosen;
    var unreadable = false;
    try {
      chosen = await ref.read(photoPickerProvider).choose();
    } on PhotoUnavailable {
      unreadable = true;
    }
    if (!mounted) return;
    setState(() {
      photoUnreadable = unreadable;
      if (chosen != null) {
        photo = chosen;
        photoBefore = null;
      }
    });
  }

  void _send() {
    hasValidated = true;
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final entries = ApplicationEntries(
      fullName: fullName.text,
      city: city.text,
      license: license.text,
      barCouncil: council.text,
      practiceAreaId: area,
      education: education.text,
      barCardPath: photoBefore,
      photo: photo,
    );
    widget.onSend(entries);
    ref
        .read(lawyerApplicationControllerProvider.notifier)
        .submit(widget.ready, entries);
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final ur = isUrduContext(context);
    final ready = widget.ready;
    final rejected = _before?.status == ApplicationStatus.rejected;
    Widget field(
      TextEditingController controller,
      String label,
      bool Function(String value) valid, {
      String? note,
      String? wrong,
    }) => TextFormField(
      controller: controller,
      onChanged: (_) => hasValidated = true,
      enabled: !ready.submitting,
      decoration: InputDecoration(
        labelText: label,
        helperText: note,
        helperMaxLines: 8,
        errorMaxLines: 8,
      ),
      validator: (value) =>
          valid(value ?? '') ? null : wrong ?? text.applicationRequired,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
    );
    return UnsavedEntries(
      hasEntries: () => _changed,
      busy: ready.submitting,
      child: Form(
        key: form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            if (rejected)
              EntryCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(text.applicationStatusRejected),
                    const SizedBox(height: 8),
                    Text(
                      text.applicationReason,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      _before!.rejectionReason!,
                      textDirection:
                          Bidi.detectRtlDirectionality(
                            _before!.rejectionReason!,
                          )
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
            field(
              fullName,
              text.applicationName,
              validFullName,
              note: text.applicationNameNote,
              wrong: text.applicationNameRequired,
            ),
            field(
              license,
              text.applicationLicense,
              (value) => validApplicationField(value, 120),
            ),
            field(
              council,
              text.applicationCouncil,
              (value) => validApplicationField(value, 160),
            ),
            CityField(
              controller: city,
              label: text.applicationCity,
              enabled: !ready.submitting,
              missing: text.applicationChoose,
              validator: (value) => validApplicationField(value ?? '', 120)
                  ? null
                  : text.applicationRequired,
              onChanged: () => hasValidated = true,
            ),
            DropdownButtonFormField<int>(
              initialValue: area,
              style: Theme.of(context).textTheme.bodyLarge,
              isExpanded: true,
              menuMaxHeight: 400,
              hint: Text(ur ? 'منتخب کریں' : 'Choose'),
              decoration: InputDecoration(
                label: FieldLabel(text.applicationArea),
                errorMaxLines: 8,
              ),
              items: [
                for (final area in _areas)
                  DropdownMenuItem(
                    value: area.id,
                    child: Text(ur ? area.urdu : area.english),
                  ),
              ],
              validator: (value) =>
                  value == null ? text.applicationChoose : null,
              onChanged: ready.submitting
                  ? null
                  : (value) => setState(() {
                      hasValidated = true;
                      area = value;
                    }),
            ),
            field(
              education,
              text.applicationEducation,
              (value) => validApplicationField(value, 300),
              note: text.applicationEducationNote,
            ),
            _BarCardPhoto(
              photo: photo,
              before: photoBefore != null,
              problem: photoUnreadable
                  ? text.applicationPhotoUnreadable
                  : ready.photoFailed && photo != null
                  ? text.applicationPhotoFailed
                  : null,
              onChoose: ready.submitting ? null : _choosePhoto,
              onRemove: ready.submitting
                  ? null
                  : () => setState(() {
                      photo = null;
                      photoBefore = null;
                    }),
            ),
            Text(
              ur
                  ? 'منظوری کے بعد یہ اکاؤنٹ وکیل کا اکاؤنٹ بن جائے گا۔ وکیلوں کو بھیجی گئی آپ کی وہ درخواستیں ختم ہو جائیں گی جن کا کوئی مقدمہ نہیں۔'
                  : 'After approval, this account becomes a lawyer account. Your own requests to lawyers that have no case will end.',
            ),
            if (ready.submitting) const LinearProgressIndicator(),
            FilledButton(
              onPressed: ready.submitting ? null : _send,
              child: Text(
                ready.submitting
                    ? text.applicationSaving
                    : rejected
                    ? text.applicationResubmit
                    : text.applicationSend,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The photo of the bar card, which an applicant can add.
class _BarCardPhoto extends StatelessWidget {
  const _BarCardPhoto({
    required this.photo,
    required this.before,
    required this.problem,
    required this.onChoose,
    required this.onRemove,
  });
  final Uint8List? photo;

  /// Whether the photo of the last application stays.
  final bool before;
  final String? problem;
  final VoidCallback? onChoose;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final small = Theme.of(context).textTheme.bodySmall!;
    final p = HaqPalette.of(context);
    final added = photo != null || before;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          text.applicationPhoto,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (added)
          Row(
            spacing: 12,
            children: [
              if (photo case final photo?)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    photo,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) =>
                        const HaqIconBox(Icons.badge_outlined, size: 56),
                  ),
                )
              else
                const HaqIconBox(Icons.badge_outlined, size: 56),
              Expanded(
                child: Text(
                  photo == null
                      ? text.applicationPhotoBefore
                      : text.applicationPhotoAdded,
                ),
              ),
              IconButton(
                onPressed: onRemove,
                tooltip: text.applicationPhotoRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        if (problem case final problem?) HaqActionNotice(message: problem),
        OutlinedButton.icon(
          onPressed: onChoose,
          icon: const Icon(Icons.add_a_photo_outlined, size: 18),
          label: Text(
            added ? text.applicationPhotoChange : text.applicationPhotoAdd,
          ),
        ),
        Text(text.applicationPhotoNote, style: small.copyWith(color: p.mute)),
      ],
    );
  }
}
