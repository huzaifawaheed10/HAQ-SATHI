import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/router/signed_in_user.dart';
import '../../../app/widgets/entry_header.dart';
import '../../../app/widgets/entry_page.dart';
import '../../../app/widgets/leave_scope.dart';
import '../../../core/places/cities.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../lawyer_application/domain/lawyer_application.dart';
import '../data/former_suspensions_repository.dart';
import '../domain/admin_review.dart';
import 'admin_review_controller.dart';
import 'suspended_lawyers.dart';
import 'verified_lawyers.dart';

/// Nothing while the server cannot say.
final _formerSuspensionsProvider =
    FutureProvider.autoDispose<Map<String, FormerSuspension>>((ref) async {
      final owner = ref.watch(adminOwnerProvider);
      if (owner == null) return const {};
      return ref.watch(formerSuspensionsRepositoryProvider).load(owner);
    }, retry: (_, _) => null);

class AdminReviewScreen extends ConsumerWidget {
  const AdminReviewScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(adminReviewControllerProvider);
    final ur = Localizations.localeOf(context).languageCode == 'ur';
    final former = ref.watch(_formerSuspensionsProvider).value ?? const {};
    // What the applicant entered, in its own order after an Urdu label.
    String own(String value) => ur ? isolated(value) : value;
    // The design's title for this screen (frame S12). The Account page link
    // keeps its own label, adminReviewTitle.
    final title = ur ? 'وکیل کی تصدیق' : 'Verify Advocate';
    return EntryPage(
      compactHeader: true,
      title: title,
      brandedAppBar: true,
      header: EntryScreenHeader.neutral(title: title, pill: null),
      children: [
        if (state is AdminReviewLoading) ...[
          const LinearProgressIndicator(),
          Text(text.adminReviewLoading),
        ] else if (state is AdminReviewFailure) ...[
          EntryCard(
            child: Text(
              state.uncertain
                  ? text.adminReviewUncertain
                  : text.adminReviewError,
            ),
          ),
          OutlinedButton(
            onPressed: () =>
                ref.read(adminReviewControllerProvider.notifier).retry(),
            child: Text(text.retry),
          ),
        ] else if (state is AdminReviewReady) ...[
          if (state.busy) const LinearProgressIndicator(),
          if (state.items.isEmpty)
            EntryCard(child: Text(text.adminReviewEmpty)),
          for (final item in state.items) ...[
            EntryCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.name?.trim().isNotEmpty == true
                        ? item.name!
                        : text.adminReviewUnnamed,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text('${text.applicationLicense}: ${own(item.license)}'),
                  Text('${text.applicationCouncil}: ${own(item.council)}'),
                  if (item.city case final city? when city.trim().isNotEmpty)
                    Text(
                      '${text.adminReviewCity}: ${own(cityLabel(city, urdu: ur))}',
                    ),
                  Text(
                    '${text.adminReviewSubmitted}: ${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(item.submittedAt.toLocal())}',
                  ),
                  if (former[item.id] case final old?) ...[
                    const SizedBox(height: 8),
                    Text(
                      text.formerSuspension(
                        DateFormat.yMMMd(
                          Localizations.localeOf(context).toString(),
                        ).format(old.suspendedAt.toLocal()),
                        own(old.council),
                        own(old.reason),
                      ),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (!validFullName(item.name ?? '')) ...[
                    Text(text.adminReviewNameMissing),
                    const SizedBox(height: 8),
                  ],
                  FilledButton(
                    onPressed: state.busy || !validFullName(item.name ?? '')
                        ? null
                        : () => _approve(context, ref, state, item),
                    child: Text(text.adminReviewApprove),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    onPressed: state.busy
                        ? null
                        : () => _reject(context, ref, state, item),
                    child: Text(text.adminReviewReject),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
        const SizedBox(height: 12),
        const VerifiedLawyers(),
        const SizedBox(height: 12),
        const SuspendedLawyers(),
        const SizedBox(height: 12),
        TextButton(
          onPressed: state is AdminReviewReady && state.busy
              ? null
              : () => context.canPop()
                    ? context.pop()
                    : context.go(adminOverviewPath),
          child: Text(MaterialLocalizations.of(context).backButtonTooltip),
        ),
      ],
    );
  }

  Future<void> _approve(
    BuildContext context,
    WidgetRef ref,
    AdminReviewReady state,
    PendingApplication item,
  ) async {
    final text = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(text.adminReviewApprove),
        content: Text(text.adminReviewConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(text.adminReviewApprove),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref
          .read(adminReviewControllerProvider.notifier)
          .decide(state, item, approve: true);
      // The lawyer now belongs in the list of verified ones.
      if (context.mounted) ref.invalidate(verifiedLawyersProvider);
    }
  }

  Future<void> _reject(
    BuildContext context,
    WidgetRef ref,
    AdminReviewReady state,
    PendingApplication item,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectionDialog(
        reason: ref
            .read(adminReviewControllerProvider.notifier)
            .unsentReason(item),
      ),
    );
    if (reason != null && context.mounted) {
      await ref
          .read(adminReviewControllerProvider.notifier)
          .decide(state, item, approve: false, reason: reason);
    }
  }
}

class _RejectionDialog extends StatefulWidget {
  const _RejectionDialog({required this.reason});

  /// What was entered for a try that failed.
  final String? reason;
  @override
  State<_RejectionDialog> createState() => _RejectionDialogState();
}

class _RejectionDialogState extends State<_RejectionDialog> {
  late final controller = TextEditingController(text: widget.reason);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context);
    final valid =
        controller.text.trim().isNotEmpty &&
        controller.text.trim().runes.length <= 1000;
    return UnsavedEntries(
      hasEntries: () => controller.text.trim().isNotEmpty,
      child: AlertDialog(
        title: Text(text.adminReviewReject),
        content: SingleChildScrollView(
          child: TextField(
            controller: controller,
            onChanged: (_) => setState(() {}),
            maxLength: 1000,
            maxLines: 4,
            decoration: InputDecoration(labelText: text.adminReviewReason),
            enableIMEPersonalizedLearning: false,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => LeaveScope.back(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: valid
                ? () => Navigator.pop(context, controller.text.trim())
                : null,
            child: Text(text.adminReviewReject),
          ),
        ],
      ),
    );
  }
}
