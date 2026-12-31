import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Bidi, DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/citizen_navigation.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/lawyer_application.dart';
import 'lawyer_application_controller.dart';

bool _isUrdu(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ur';

String _t(BuildContext context, String en, String urdu) =>
    _isUrdu(context) ? urdu : en;

/// The applicant's own view of their lawyer application: the home screen of a
/// citizen whose application is pending or rejected, and opened from Profile &
/// Settings. The design does not show it, so it has a field with the title
/// only.
class LawyerApplicationStatusScreen extends ConsumerWidget {
  const LawyerApplicationStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(lawyerApplicationControllerProvider);
    final title = text.lawyerApplicationTitle;
    return EntryPage(
      title: title,
      showBackButton: true,
      onRefresh: () async =>
          ref.read(lawyerApplicationControllerProvider.notifier).reload(),
      // It counts to History, where the other requests of a citizen are.
      bottomNavigationBar: const CitizenNavigation(selectedIndex: 3),
      children: [
        if (state is ApplicationLoading) ...[
          const LinearProgressIndicator(),
          Text(text.applicationLoading),
        ] else if (state is ApplicationError) ...[
          Text(
            state.uncertain
                ? text.applicationUncertain
                : text.applicationFailed,
          ),
          OutlinedButton(
            onPressed: ref
                .read(lawyerApplicationControllerProvider.notifier)
                .reload,
            child: Text(text.retry),
          ),
        ] else if (state is ApplicationReady) ...[
          ApplicationStatusCard(application: state.application),
          // A pending application cannot be changed until it is reviewed.
          if (state.application?.status != ApplicationStatus.pending)
            FilledButton(
              onPressed: () => context.push(lawyerApplicationPath),
              child: Text(
                state.application == null
                    ? _t(context, 'Start your application', 'درخواست شروع کریں')
                    : _t(
                        context,
                        'Correct your details',
                        'اپنی معلومات درست کریں',
                      ),
              ),
            ),
          Text(
            text.serverCitizen,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: HaqPalette.of(context).mute),
          ),
        ],
      ],
    );
  }
}

/// Status, submission date, review date when there is one and, for a rejected
/// application, the reason the administrator gave. [application] is null when the citizen has not
/// applied. Also shown on the form once an application is pending.
class ApplicationStatusCard extends StatelessWidget {
  const ApplicationStatusCard({super.key, required this.application});
  final LawyerApplication? application;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final status = application?.status;
    final submitted = application?.submittedAt;
    final reviewed = application?.reviewedAt;
    final reason = application?.rejectionReason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        HaqRows([
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    _t(context, 'Status', 'حیثیت'),
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: HaqPalette.of(context).mute,
                    ),
                  ),
                  _statusChip(context, status),
                ],
              ),
            ),
          ),
          if (submitted != null)
            HaqFact(
              _t(context, 'Submitted', 'جمع کرانے کی تاریخ'),
              _date(context, submitted),
            ),
          // Only when the server sends one; a pending application has none.
          if (reviewed != null)
            HaqFact(
              _t(context, 'Reviewed', 'جائزے کی تاریخ'),
              _date(context, reviewed),
            ),
        ]),
        Text(switch (status) {
          null => text.applicationIntro,
          ApplicationStatus.pending => text.applicationStatusPending,
          ApplicationStatus.rejected => text.applicationStatusRejected,
        }),
        if (status == ApplicationStatus.rejected && reason != null)
          HaqSection(
            title: text.applicationReason,
            gap: 4,
            // The reason keeps its own direction inside either language.
            child: Text(
              reason,
              textDirection: Bidi.detectRtlDirectionality(reason)
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              textAlign: TextAlign.start,
            ),
          ),
      ],
    );
  }

  /// A server time as a local date, for example "2 Jan 2099".
  String _date(BuildContext context, DateTime time) => DateFormat(
    'd MMM yyyy',
    Localizations.localeOf(context).toString(),
  ).format(time.toLocal());
}

HaqChip _statusChip(BuildContext context, ApplicationStatus? status) =>
    switch (status) {
      null => HaqChip(_t(context, 'Not applied yet', 'ابھی درخواست نہیں دی')),
      ApplicationStatus.pending => HaqChip(
        _t(context, 'Pending review', 'جائزہ زیر التوا'),
        tone: HaqTone.gold,
      ),
      ApplicationStatus.rejected => HaqChip(
        _t(context, 'Rejected', 'مسترد'),
        tone: HaqTone.red,
      ),
    };
