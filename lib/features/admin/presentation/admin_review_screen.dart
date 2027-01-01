import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_access.dart';
import '../../../app/widgets/feedback_states.dart';
import '../../../app/widgets/haq_parts.dart';
import '../../../core/text/bidi_isolate.dart';
import '../../../core/text/mid_dot.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'admin_page.dart';
import 'admin_review_controller.dart';
import 'suspended_lawyers.dart';
import 'verified_lawyers.dart';

/// The Lawyers tab: who waits for a decision, who is verified and who is
/// suspended.
class AdminReviewScreen extends ConsumerWidget {
  const AdminReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context);
    final state = ref.watch(adminReviewControllerProvider);
    final ur = isUrduContext(context);
    String own(String value) => ur ? isolated(value) : value;
    return AdminPage(
      tab: AdminTab.lawyers,
      children: [
        Text(text.adminWaiting, style: Theme.of(context).textTheme.titleMedium),
        ...switch (state) {
          AdminReviewLoading() => [
            const LinearProgressIndicator(),
            Text(text.adminReviewLoading),
          ],
          AdminReviewFailure(:final uncertain) => [
            HaqActionNotice(
              message: uncertain
                  ? text.adminReviewUncertain
                  : text.adminReviewError,
              actionLabel: text.retry,
              onAction: () =>
                  ref.read(adminReviewControllerProvider.notifier).retry(),
            ),
          ],
          AdminReviewReady(:final items) => [
            if (items.isEmpty)
              Text(text.adminReviewEmpty)
            else
              HaqRows([
                for (final item in items)
                  HaqLinkRow(
                    label: item.name?.trim().isNotEmpty == true
                        ? item.name!
                        : text.adminReviewUnnamed,
                    detail:
                        '${own(item.council)}$midDot'
                        '${own(DateFormat('d MMM yyyy').format(item.submittedAt.toLocal()))}',
                    end: HaqChip(text.adminPending, tone: HaqTone.gold),
                    onTap: () => context.push(
                      Uri(
                        path: adminApplicationPath,
                        queryParameters: {'id': item.id},
                      ).toString(),
                    ),
                  ),
              ]),
          ],
        },
        const HaqLine(),
        const VerifiedLawyers(),
        const HaqLine(),
        const SuspendedLawyers(),
      ],
    );
  }
}
