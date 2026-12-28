import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/presentation/authentication_controller.dart';
import '../domain/lawyer_application.dart';
import 'lawyer_application_controller.dart';
import 'lawyer_application_status_screen.dart';

/// What the applicant typed.
typedef _Entries = ({String fullName, String license, String council});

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
  _Entries? _sent;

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
  final _Entries? entries;
  final ValueChanged<_Entries> onSend;
  @override
  ConsumerState<_ApplicationForm> createState() => _ApplicationFormState();
}

class _ApplicationFormState extends ConsumerState<_ApplicationForm> {
  final form = GlobalKey<FormState>();
  bool hasValidated = false;
  late final fullName = TextEditingController(
    text: widget.entries?.fullName ?? widget.ready.savedName,
  );
  late final license = TextEditingController(
    text: widget.entries?.license ?? widget.ready.application?.license,
  );
  late final council = TextEditingController(
    text: widget.entries?.council ?? widget.ready.application?.barCouncil,
  );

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
    fullName.dispose();
    license.dispose();
    council.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final rejected =
        widget.ready.application?.status == ApplicationStatus.rejected;
    final sent = widget.ready.application;
    return UnsavedEntries(
      hasEntries: () =>
          fullName.text.trim() != (widget.ready.savedName ?? '').trim() ||
          license.text.trim() != (sent?.license ?? '') ||
          council.text.trim() != (sent?.barCouncil ?? ''),
      busy: widget.ready.submitting,
      child: Form(
        key: form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rejected) ...[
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
                      widget.ready.application!.rejectionReason!,
                      textDirection:
                          Bidi.detectRtlDirectionality(
                            widget.ready.application!.rejectionReason!,
                          )
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      textAlign: TextAlign.start,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: fullName,
              onChanged: (_) => hasValidated = true,
              enabled: !widget.ready.submitting,
              decoration: InputDecoration(
                labelText: text.applicationName,
                helperText: text.applicationNameNote,
                helperMaxLines: 8,
                errorMaxLines: 8,
              ),
              validator: (value) => validFullName(value ?? '')
                  ? null
                  : text.applicationNameRequired,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: license,
              onChanged: (_) => hasValidated = true,
              enabled: !widget.ready.submitting,
              decoration: InputDecoration(
                labelText: text.applicationLicense,
                errorMaxLines: 8,
              ),
              validator: (value) => validApplicationField(value ?? '', 120)
                  ? null
                  : text.applicationRequired,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: council,
              onChanged: (_) => hasValidated = true,
              enabled: !widget.ready.submitting,
              decoration: InputDecoration(
                labelText: text.applicationCouncil,
                errorMaxLines: 8,
              ),
              validator: (value) => validApplicationField(value ?? '', 160)
                  ? null
                  : text.applicationRequired,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
            ),
            const SizedBox(height: 16),
            Text(
              Localizations.localeOf(context).languageCode == 'ur'
                  ? 'منظوری کے بعد یہ اکاؤنٹ وکیل کا اکاؤنٹ بن جائے گا۔ وکیلوں کو بھیجی گئی آپ کی وہ درخواستیں ختم ہو جائیں گی جن کا کوئی مقدمہ نہیں۔'
                  : 'After approval, this account becomes a lawyer account. Your own requests to lawyers that have no case will end.',
            ),
            const SizedBox(height: 12),
            if (widget.ready.submitting) const LinearProgressIndicator(),
            FilledButton(
              onPressed: widget.ready.submitting
                  ? null
                  : () {
                      hasValidated = true;
                      if (!form.currentState!.validate()) return;
                      FocusScope.of(context).unfocus();
                      widget.onSend((
                        fullName: fullName.text,
                        license: license.text,
                        council: council.text,
                      ));
                      ref
                          .read(lawyerApplicationControllerProvider.notifier)
                          .submit(
                            widget.ready,
                            fullName: fullName.text,
                            license: license.text,
                            council: council.text,
                          );
                    },
              child: Text(
                widget.ready.submitting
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
