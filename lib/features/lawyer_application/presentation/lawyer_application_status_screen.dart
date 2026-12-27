import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Bidi, DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../discovery/presentation/discovery_style.dart';
import '../domain/lawyer_application.dart';
import 'lawyer_application_controller.dart';

bool _isUrdu(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ur';

String _t(BuildContext context, String en, String urdu) =>
    _isUrdu(context) ? urdu : en;

/// The applicant's own view of their lawyer application: the home screen of a
/// citizen whose application is pending or rejected, and opened from Profile &
/// Settings. The design has no frame for it, so it uses the branded top bar
/// and heading row of the other citizen screens.
class LawyerApplicationStatusScreen extends ConsumerWidget {
  const LawyerApplicationStatusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(lawyerApplicationControllerProvider);
    final title = text.lawyerApplicationTitle;
    final buttonStyle = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
    );
    return EntryPage(
      title: title,
      compactHeader: true,
      brandedAppBar: true,
      header: EntryScreenHeader.neutral(title: title, pill: null),
      onRefresh: () async =>
          ref.read(lawyerApplicationControllerProvider.notifier).reload(),
      // Opened from Profile, which keeps the History tab selected.
      bottomNavigationBar: const CitizenDiscoveryNavigation(selectedIndex: 3),
      children: [
        if (state is ApplicationLoading) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
          Text(text.applicationLoading),
        ] else if (state is ApplicationError) ...[
          EntryCard(
            child: Text(
              state.uncertain
                  ? text.applicationUncertain
                  : text.applicationFailed,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: ref
                .read(lawyerApplicationControllerProvider.notifier)
                .reload,
            child: Text(text.retry),
          ),
        ] else if (state is ApplicationReady) ...[
          ApplicationStatusCard(application: state.application),
          // A pending application cannot be changed until it is reviewed.
          if (state.application?.status != ApplicationStatus.pending) ...[
            const SizedBox(height: 16),
            FilledButton(
              style: buttonStyle,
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
          ],
          const SizedBox(height: 12),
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
    return EntryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(context, _t(context, 'Status', 'حیثیت'), _StatusChip(status)),
          if (submitted != null) ...[
            const SizedBox(height: 8),
            _row(
              context,
              _t(context, 'Submitted', 'جمع کرانے کی تاریخ'),
              _date(context, submitted),
            ),
          ],
          // Only when the server sends one; a pending application has none.
          if (reviewed != null) ...[
            const SizedBox(height: 8),
            _row(
              context,
              _t(context, 'Reviewed', 'جائزے کی تاریخ'),
              _date(context, reviewed),
            ),
          ],
          const SizedBox(height: 12),
          Text(switch (status) {
            null => text.applicationIntro,
            ApplicationStatus.pending => text.applicationStatusPending,
            ApplicationStatus.rejected => text.applicationStatusRejected,
          }),
          if (status == ApplicationStatus.rejected && reason != null) ...[
            const SizedBox(height: 12),
            Text(text.applicationReason, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            // The reason keeps its own direction inside either language.
            Text(
              reason,
              textDirection: Bidi.detectRtlDirectionality(reason)
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              textAlign: TextAlign.start,
            ),
          ],
        ],
      ),
    );
  }

  /// A server time as a local date, for example "2 Jan 2099".
  Widget _date(BuildContext context, DateTime time) => Text(
    DateFormat(
      'd MMM yyyy',
      Localizations.localeOf(context).toString(),
    ).format(time.toLocal()),
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontWeight: FontWeight.w600),
  );

  /// Label at the start, value at the end; wraps on a narrow screen.
  Widget _row(BuildContext context, String label, Widget value) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: HaqPalette.of(context).mute),
        ),
        value,
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);
  final ApplicationStatus? status;

  @override
  Widget build(BuildContext context) {
    final p = HaqPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final (label, background, foreground) = switch (status) {
      null => (
        _t(context, 'Not applied yet', 'ابھی درخواست نہیں دی'),
        p.mint,
        p.green,
      ),
      // The design's "Pending" pill (frame S12), the same in both themes.
      ApplicationStatus.pending => (
        _t(context, 'Pending review', 'جائزہ زیر التوا'),
        const Color(0xFFF6EBD2),
        const Color(0xFF7B5819),
      ),
      ApplicationStatus.rejected => (
        _t(context, 'Rejected', 'مسترد'),
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontFamilyFallback: const ['NotoNastaliqUrdu'],
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}
